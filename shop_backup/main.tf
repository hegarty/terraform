# Daily Shopify product and inventory backup (hegarty/shop_backup): a Lambda
# function, run by EventBridge Scheduler, that writes a dated snapshot to an
# existing bucket. See shop_docs ADR-0015.
#
# Deliberately outside any VPC and independent of EKS, so backups continue
# while the cluster is torn down. Everything here is meant to be retained by
# eks-lifecycle.
#
# Least privilege: the function can read one secret, write objects under its
# own tenant prefix (it can't list, read, or delete anything), and write its
# own logs. The bucket's Object Lock protects earlier snapshots even from a
# misbehaving run.

data "aws_caller_identity" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  log_group  = "/aws/lambda/${var.name}"
  metric_ns  = "CommerceIntel/ShopBackup"
}

# Pins the exact object version, so re-running apply deploys exactly what was
# reviewed (and `make publish` never overwrites a key anyway).
data "aws_s3_object" "artifact" {
  bucket = var.artifact_bucket_name
  key    = var.artifact_key
}

# --- Function ---------------------------------------------------------------

resource "aws_cloudwatch_log_group" "this" {
  name              = local.log_group
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = var.name
  description        = "shop_backup Lambda for tenant ${var.tenant}"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "lambda" {
  statement {
    sid       = "WriteOwnLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.this.arn}:*"]
  }
  statement {
    sid       = "ReadShopifyAppCredentials"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [var.credentials_secret_arn]
  }
  statement {
    sid       = "WriteSnapshots"
    actions   = ["s3:PutObject"]
    resources = ["${var.backup_bucket_arn}/${var.tenant}/*"]
  }
}

resource "aws_iam_role_policy" "lambda" {
  name   = "${var.name}-policy"
  role   = aws_iam_role.lambda.id
  policy = data.aws_iam_policy_document.lambda.json
}

resource "aws_lambda_function" "this" {
  function_name = var.name
  description   = "Daily Shopify product + inventory backup for ${var.tenant} (hegarty/shop_backup)"
  role          = aws_iam_role.lambda.arn

  runtime       = "provided.al2023"
  handler       = "bootstrap"
  architectures = ["arm64"]

  s3_bucket         = var.artifact_bucket_name
  s3_key            = var.artifact_key
  s3_object_version = data.aws_s3_object.artifact.version_id

  memory_size = var.memory_size
  timeout     = var.timeout_seconds

  environment {
    variables = {
      BACKUP_TENANT                 = var.tenant
      SHOPIFY_SHOP                  = var.shop
      SHOPIFY_CREDENTIALS_SECRET_ID = var.credentials_secret_arn
      BACKUP_BUCKET                 = var.backup_bucket_name
    }
  }

  # The function logs JSON itself (slog); Text keeps each line as written so
  # the metric filter below can match on its fields.
  logging_config {
    log_format = "Text"
    log_group  = aws_cloudwatch_log_group.this.name
  }

  tags = var.tags

  depends_on = [aws_iam_role_policy.lambda]
}

# Scheduler invokes asynchronously. One Lambda retry covers a transient
# Shopify or network failure; a rerun is safe (the day's keys are rewritten as
# new object versions; the earlier ones stay locked).
resource "aws_lambda_function_event_invoke_config" "this" {
  function_name                = aws_lambda_function.this.function_name
  maximum_retry_attempts       = 1
  maximum_event_age_in_seconds = 3600
}

# --- Schedule ---------------------------------------------------------------

data "aws_iam_policy_document" "scheduler_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["scheduler.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

resource "aws_iam_role" "scheduler" {
  name               = "${var.name}-scheduler"
  description        = "EventBridge Scheduler: invoke ${var.name}"
  assume_role_policy = data.aws_iam_policy_document.scheduler_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "scheduler" {
  statement {
    sid       = "InvokeBackup"
    actions   = ["lambda:InvokeFunction"]
    resources = [aws_lambda_function.this.arn]
  }
}

resource "aws_iam_role_policy" "scheduler" {
  name   = "${var.name}-scheduler-policy"
  role   = aws_iam_role.scheduler.id
  policy = data.aws_iam_policy_document.scheduler.json
}

resource "aws_scheduler_schedule" "this" {
  name        = var.name
  description = "Daily Shopify backup for ${var.tenant}"
  state       = var.schedule_enabled ? "ENABLED" : "DISABLED"

  schedule_expression          = var.schedule_expression
  schedule_expression_timezone = var.schedule_timezone

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = aws_lambda_function.this.arn
    role_arn = aws_iam_role.scheduler.arn
    input    = "{}"

    retry_policy {
      maximum_retry_attempts       = 2
      maximum_event_age_in_seconds = 3600
    }
  }
}

# --- Alerting ---------------------------------------------------------------
# Subscriptions are added out-of-band (an email address doesn't belong in a
# public repo); until then the alarms still record state in CloudWatch.

resource "aws_sns_topic" "alerts" {
  name = "${var.name}-alerts"
  tags = var.tags
}

# One datapoint per completed snapshot, from the function's own success log
# line ({"msg":"snapshot complete","tenant":...}).
resource "aws_cloudwatch_log_metric_filter" "completed" {
  name           = "${var.name}-snapshot-complete"
  log_group_name = aws_cloudwatch_log_group.this.name
  pattern        = "{ $.msg = \"snapshot complete\" }"

  metric_transformation {
    name       = "SnapshotsCompleted"
    namespace  = local.metric_ns
    value      = "1"
    dimensions = { Tenant = "$.tenant" }
    unit       = "Count"
  }
}

# Fast signal: any failed invocation.
resource "aws_cloudwatch_metric_alarm" "errors" {
  alarm_name        = "${var.name}-errors"
  alarm_description = "shop_backup ${var.tenant}: an invocation failed. Check ${local.log_group}."

  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  dimensions          = { FunctionName = aws_lambda_function.this.function_name }
  statistic           = "Sum"
  period              = 3600
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = var.tags
}

# The signal that matters: no completed snapshot for 26 hours, whatever the
# cause (errors, a disabled schedule, a deleted function, a timeout). 26 h, not
# 24 h, absorbs run-time drift and the 25-hour day at the end of DST. Missing
# data is breaching, so it alarms right after creation until the first run.
resource "aws_cloudwatch_metric_alarm" "missed" {
  alarm_name        = "${var.name}-no-snapshot"
  alarm_description = "shop_backup ${var.tenant}: no completed snapshot in 26 hours."

  namespace           = local.metric_ns
  metric_name         = "SnapshotsCompleted"
  dimensions          = { Tenant = var.tenant }
  statistic           = "Sum"
  period              = 3600
  evaluation_periods  = 26
  datapoints_to_alarm = 26
  threshold           = 1
  comparison_operator = "LessThanThreshold"
  treat_missing_data  = "breaching"

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
  tags          = var.tags
}

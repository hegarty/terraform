output "function_name" {
  value       = aws_lambda_function.this.function_name
  description = "Lambda function name (invoke it by hand to take a snapshot now)"
}

output "function_arn" {
  value       = aws_lambda_function.this.arn
  description = "Lambda function ARN"
}

output "role_arn" {
  value       = aws_iam_role.lambda.arn
  description = "The function's execution role"
}

output "schedule_arn" {
  value       = aws_scheduler_schedule.this.arn
  description = "EventBridge Scheduler schedule ARN"
}

output "alerts_topic_arn" {
  value       = aws_sns_topic.alerts.arn
  description = "SNS topic both alarms notify; subscribe to it out-of-band"
}

output "log_group_name" {
  value       = aws_cloudwatch_log_group.this.name
  description = "The function's log group"
}

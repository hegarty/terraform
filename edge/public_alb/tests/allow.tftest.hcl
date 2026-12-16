mock_provider "aws" {
  mock_resource "aws_lb" {
    defaults = { arn = "arn:aws:elasticloadbalancing:us-east-1:111111111111:loadbalancer/app/t/1" }
  }
  mock_resource "aws_wafv2_ip_set" {
    defaults = { arn = "arn:aws:wafv2:us-east-1:111111111111:regional/ipset/t/1" }
  }
  mock_resource "aws_wafv2_web_acl" {
    defaults = { arn = "arn:aws:wafv2:us-east-1:111111111111:regional/webacl/t/1" }
  }
  mock_resource "aws_lb_listener" {
    defaults = { arn = "arn:aws:elasticloadbalancing:us-east-1:111111111111:listener/app/t/1/2" }
  }
  mock_resource "aws_lb_target_group" {
    defaults = { arn = "arn:aws:elasticloadbalancing:us-east-1:111111111111:targetgroup/t/1" }
  }
  mock_resource "aws_acm_certificate_validation" {
    defaults = { arn = "arn:aws:acm:us-east-1:111111111111:certificate/x" }
  }
  override_data {
    target = data.aws_nat_gateway.allowed["nat-1"]
    values = { public_ip = "198.51.100.9" }
  }
  override_data {
    target = data.aws_ssm_parameter.allowed_sources[0]
    values = { value = " 203.0.113.7 , 198.51.100.0/24,203.0.113.7" }
  }
}
variables {
  name              = "t"
  vpc_id            = "vpc-1"
  vpc_cidr          = "10.0.0.0/16"
  public_subnet_ids = ["s1", "s2"]
  certificate_arn   = "arn:aws:acm:us-east-1:111111111111:certificate/x"
  routes            = { kc = { hostname = "auth.example.com", path_patterns = ["/realms/x/*"], health_check_path = "/h", priority = 10, strict_paths = true } }
}
run "allow_list" {
  command = apply
  variables {
    allowed_source_parameter = "/eks-prod/edge/allowed-sources"
    allowed_nat_gateway_ids  = ["nat-1"]
  }
  assert {
    condition     = toset(aws_wafv2_ip_set.allowed_sources[0].addresses) == toset(["203.0.113.7/32", "198.51.100.0/24", "198.51.100.9/32"])
    error_message = "addresses"
  }
  assert {
    condition     = length(aws_wafv2_web_acl.this[0].rule) == 2
    error_message = "rules"
  }
  # WAFv2 rejects descriptions outside this pattern (CreateIPSet/CreateWebACL
  # ValidationException); mocks don't, so check it here.
  assert {
    condition = alltrue([for d in [aws_wafv2_ip_set.allowed_sources[0].description, aws_wafv2_web_acl.this[0].description] :
    can(regex("^[\\w+=:#@/\\-,\\.][\\w+=:#@/\\-,\\.\\s]+[\\w+=:#@/\\-,\\.]$", d))])
    error_message = "WAF descriptions must match AWS's allowed pattern (no parentheses etc.)"
  }
}
run "no_allow_list" {
  command = apply
  assert {
    condition     = length(aws_wafv2_ip_set.allowed_sources) == 0 && length(aws_wafv2_web_acl.this[0].rule) == 1
    error_message = "unchanged without parameter"
  }
}

mock_provider "aws" {
  override_data {
    target = data.aws_ssm_parameter.allowed_sources[0]
    values = { value = "0.0.0.0/0" }
  }
}
variables {
  name                     = "t"
  vpc_id                   = "vpc-1"
  vpc_cidr                 = "10.0.0.0/16"
  public_subnet_ids        = ["s1", "s2"]
  certificate_arn          = "arn:aws:acm:us-east-1:111111111111:certificate/x"
  routes                   = { kc = { hostname = "auth.example.com", path_patterns = ["/realms/x/*"], health_check_path = "/h", priority = 10 } }
  allowed_source_parameter = "/p"
}
run "open_world_refused" {
  command         = plan
  expect_failures = [aws_wafv2_ip_set.allowed_sources]
}

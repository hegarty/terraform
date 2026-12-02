terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.31, < 6.0" # 5.31: aws_lambda_function.logging_config
    }
  }
}

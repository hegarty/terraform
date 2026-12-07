terraform {
  required_version = ">= 1.7"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # 5.81 made thumbprint_list optional; AWS validates GitHub's OIDC
      # certificate against its own trusted CAs, so no thumbprint is pinned.
      version = ">= 5.81, < 6.0"
    }
  }
}

terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    # bucket, key, region — set via backend.hcl (see bootstrap/ + backend.hcl.example)
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "ecolink"
      Environment = "production"
      ManagedBy   = "terraform"
    }
  }
}

terraform {
  required_version = ">= 1.12.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    region       = "eu-west-2"
    bucket       = "kane-97-tfstate-bucket"
    key          = "secure-landing-zone/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "secure-landing-zone"
      ManagedBy   = "terraform"
      Environment = var.environment
    }
  }
}
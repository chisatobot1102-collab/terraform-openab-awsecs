terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Uncomment after first apply to migrate state to S3
  # backend "s3" {
  #   bucket         = "openab-tfstate-ACCOUNT_ID"
  #   key            = "terraform-openab-awsecs/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-locks"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "openab"
      ManagedBy = "terraform"
    }
  }
}

terraform {
  required_version = ">= 1.6"

  backend "s3" {
    # Values injected via -backend-config at `terraform init` time.
    # bucket         = "<project>-tfstate"
    # key            = "dev/terraform.tfstate"
    # region         = "eu-west-1"
    # dynamodb_table = "<project>-tflock"
    encrypt = true
  }

  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.60" }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

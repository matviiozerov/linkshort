terraform {
  required_version = ">= 1.11" # ephemeral-ресурси і write-only аргументи

  # bucket і region задаються в backend.hcl, щоб той самий код працював з іншим акаунтом
  backend "s3" {
    key          = "linkshort/staging/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "linkshort"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

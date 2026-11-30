# Локальна перевірка етапу 5: секрети в Secrets Manager (LocalStack),
# які External Secrets у minikube перетворює на Kubernetes Secret.
# База тут не RDS, а PostgreSQL з k8s/overlays/staging (сервіс postgres).
terraform {
  required_version = ">= 1.11"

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

# адреса LocalStack задається змінними AWS_ENDPOINT_URL*, див. README
provider "aws" {
  region = "eu-central-1"
}

ephemeral "random_password" "db" {
  length  = 32
  special = false
}

ephemeral "random_password" "hash_salt" {
  length  = 32
  special = false
}

ephemeral "random_password" "grafana" {
  length = 24
}

module "secrets" {
  source = "../../modules/secrets"

  environment             = "staging"
  db_host                 = "postgres"
  db_password             = ephemeral.random_password.db.result
  hash_salt               = ephemeral.random_password.hash_salt.result
  grafana_password        = ephemeral.random_password.grafana.result
  recovery_window_in_days = 0
}

output "secret_names" {
  value = module.secrets.secret_names
}

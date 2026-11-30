terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

locals {
  prefix = "linkshort/${var.environment}"
}

# Значення пишуться через *_wo (write-only): Terraform передає їх в AWS,
# але не зберігає ні в плані, ні в state. Щоб перезаписати значення,
# треба збільшити відповідну *_version.

resource "aws_secretsmanager_secret" "db" {
  name                    = "${local.prefix}/db"
  description             = "Підключення до PostgreSQL"
  recovery_window_in_days = var.recovery_window_in_days
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string_wo = jsonencode({
    username = var.db_username
    password = var.db_password
    host     = var.db_host
    port     = var.db_port
    dbname   = var.db_name
  })
  secret_string_wo_version = var.db_secret_version
}

resource "aws_secretsmanager_secret" "app" {
  name                    = "${local.prefix}/app"
  description             = "Секрети застосунку"
  recovery_window_in_days = var.recovery_window_in_days
}

resource "aws_secretsmanager_secret_version" "app" {
  secret_id                = aws_secretsmanager_secret.app.id
  secret_string_wo         = jsonencode({ HASH_SALT = var.hash_salt })
  secret_string_wo_version = var.app_secret_version
}

resource "aws_secretsmanager_secret" "grafana" {
  name                    = "${local.prefix}/grafana"
  description             = "Адміністратор Grafana"
  recovery_window_in_days = var.recovery_window_in_days
}

resource "aws_secretsmanager_secret_version" "grafana" {
  secret_id = aws_secretsmanager_secret.grafana.id
  secret_string_wo = jsonencode({
    admin-user     = "admin"
    admin-password = var.grafana_password
  })
  secret_string_wo_version = 1
}

# токен бота видає @BotFather, тому значення вноситься вручну:
# aws secretsmanager put-secret-value --secret-id linkshort/<env>/telegram --secret-string '{"bot_token":"..."}'
resource "aws_secretsmanager_secret" "telegram" {
  name                    = "${local.prefix}/telegram"
  description             = "Токен Telegram-бота для Alertmanager"
  recovery_window_in_days = var.recovery_window_in_days
}

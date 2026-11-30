output "secret_arns" {
  description = "ARN секретів для політики External Secrets"
  value = [
    aws_secretsmanager_secret.db.arn,
    aws_secretsmanager_secret.app.arn,
    aws_secretsmanager_secret.grafana.arn,
    aws_secretsmanager_secret.telegram.arn,
  ]
}

output "secret_names" {
  value = {
    db       = aws_secretsmanager_secret.db.name
    app      = aws_secretsmanager_secret.app.name
    grafana  = aws_secretsmanager_secret.grafana.name
    telegram = aws_secretsmanager_secret.telegram.name
  }
}

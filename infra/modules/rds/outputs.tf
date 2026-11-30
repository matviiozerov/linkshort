output "endpoint" {
  description = "Адреса бази host:port"
  value       = aws_db_instance.this.endpoint
}

output "master_user_secret_arn" {
  description = "ARN секрету з паролем у Secrets Manager (для External Secrets на етапі 5)"
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}

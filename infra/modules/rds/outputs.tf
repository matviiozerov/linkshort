output "endpoint" {
  description = "Адреса бази host:port"
  value       = aws_db_instance.this.endpoint
}

output "address" {
  description = "Лише ім'я хоста, для рядка підключення"
  value       = aws_db_instance.this.address
}

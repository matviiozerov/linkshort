output "zone_id" {
  value = aws_route53_zone.this.zone_id
}

output "name_servers" {
  description = "NS-записи, які треба прописати в реєстратора домену"
  value       = aws_route53_zone.this.name_servers
}

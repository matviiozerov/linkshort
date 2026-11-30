output "vpc_id" {
  description = "ID мережі VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR мережі VPC"
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Публічні підмережі (балансувальники)"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Приватні підмережі (вузли EKS і RDS)"
  value       = aws_subnet.private[*].id
}

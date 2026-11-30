output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "db_endpoint" {
  value = module.rds.endpoint
}

output "db_secret_arn" {
  value = module.rds.master_user_secret_arn
}

output "name_servers" {
  value = module.dns.name_servers
}

output "deploy_role_arn" {
  description = "Роль для aws-actions/configure-aws-credentials у deploy.yml"
  value       = aws_iam_role.deploy.arn
}

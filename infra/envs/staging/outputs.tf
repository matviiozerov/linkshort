output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "db_endpoint" {
  value = module.rds.endpoint
}

output "secret_names" {
  description = "Ключі для ExternalSecret у k8s/overlays"
  value       = module.secrets.secret_names
}

output "external_secrets_role_arn" {
  description = "Анотація eks.amazonaws.com/role-arn для ServiceAccount External Secrets"
  value       = aws_iam_role.external_secrets.arn
}

output "name_servers" {
  value = module.dns.name_servers
}

output "deploy_role_arn" {
  description = "Роль для aws-actions/configure-aws-credentials у deploy.yml"
  value       = aws_iam_role.deploy.arn
}

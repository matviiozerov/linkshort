output "cluster_name" {
  description = "Назва кластера для aws eks update-kubeconfig"
  value       = aws_eks_cluster.this.name
}

output "cluster_endpoint" {
  description = "Адреса API-сервера"
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_security_group_id" {
  description = "Група безпеки, яку EKS вішає на вузли і control plane"
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "oidc_provider_arn" {
  value = aws_iam_openid_connect_provider.cluster.arn
}

output "oidc_issuer" {
  description = "Адреса issuer без https:// для умов у trust policy"
  value       = replace(aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://", "")
}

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

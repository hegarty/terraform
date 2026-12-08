output "cluster_role_name" {
  value = kubernetes_cluster_role_v1.this.metadata[0].name
}

output "group" {
  value = var.group
}

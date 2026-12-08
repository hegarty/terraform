# Admin access entry
resource "aws_eks_access_entry" "this" {
  cluster_name  = var.cluster_name
  principal_arn = var.principal_arn # e.g., the AWSReservedSSO_* role ARN you use

  # Kubernetes RBAC groups the principal is placed in, in addition to the
  # access policy below (e.g. a group bound by eks/rbac/cluster_read_only).
  kubernetes_groups = var.kubernetes_groups
}

resource "aws_eks_access_policy_association" "this" {
  cluster_name  = var.cluster_name
  principal_arn = var.principal_arn
  policy_arn    = var.policy_arn
  access_scope { type = var.access_scope_type }

  depends_on = [aws_eks_access_entry.this]
}

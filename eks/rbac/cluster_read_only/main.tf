# A read-only ClusterRole for named API groups, bound to one Kubernetes
# group. Paired with an EKS access entry that puts an IAM principal in that
# group (eks/access_entries/users `kubernetes_groups`): EKS access policies
# such as AmazonEKSViewPolicy don't cover custom resources (Flux, Karpenter,
# ...), and Kubernetes RBAC is the only way to grant read on those.
#
# Verbs are fixed to get/list/watch. Wildcard groups or resources and
# Secrets are rejected by variable validation, so this module can't be used
# to widen access beyond "read these specific kinds".

provider "kubernetes" {
  host                   = var.cluster_endpoint
  cluster_ca_certificate = base64decode(var.cluster_ca)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", var.cluster_name, "--region", var.region]
  }
}

resource "kubernetes_cluster_role_v1" "this" {
  metadata {
    name   = var.name
    labels = { "app.kubernetes.io/managed-by" = "terraform" }
  }

  dynamic "rule" {
    for_each = var.rules
    content {
      api_groups = rule.value.api_groups
      resources  = rule.value.resources
      verbs      = ["get", "list", "watch"]
    }
  }
}

resource "kubernetes_cluster_role_binding_v1" "this" {
  metadata {
    name   = var.name
    labels = { "app.kubernetes.io/managed-by" = "terraform" }
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role_v1.this.metadata[0].name
  }

  subject {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Group"
    name      = var.group
  }
}

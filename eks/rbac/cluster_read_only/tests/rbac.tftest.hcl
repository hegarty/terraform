mock_provider "kubernetes" {}

variables {
  cluster_name     = "example"
  cluster_endpoint = "https://example.invalid"
  cluster_ca       = "Y2E="
  region           = "us-east-1"
  name             = "flux-view"
  group            = "eks-lifecycle:flux-view"
  rules = [
    { api_groups = ["kustomize.toolkit.fluxcd.io"], resources = ["kustomizations"] },
    { api_groups = ["source.toolkit.fluxcd.io"], resources = ["gitrepositories"] },
  ]
}

run "grants_read_only_verbs_to_the_group" {
  command = plan

  assert {
    condition     = alltrue([for r in kubernetes_cluster_role_v1.this.rule : r.verbs == tolist(["get", "list", "watch"])])
    error_message = "every rule must be get/list/watch only"
  }
  assert {
    condition     = length(kubernetes_cluster_role_v1.this.rule) == 2
    error_message = "one rule per input rule"
  }
  assert {
    condition     = kubernetes_cluster_role_binding_v1.this.subject[0].kind == "Group" && kubernetes_cluster_role_binding_v1.this.subject[0].name == "eks-lifecycle:flux-view"
    error_message = "the binding must target the configured group"
  }
  assert {
    condition     = kubernetes_cluster_role_binding_v1.this.role_ref[0].name == "flux-view"
    error_message = "the binding must reference this module's role"
  }
}

run "rejects_wildcard_resources" {
  command = plan
  variables {
    rules = [{ api_groups = ["kustomize.toolkit.fluxcd.io"], resources = ["*"] }]
  }
  expect_failures = [var.rules]
}

run "rejects_wildcard_groups" {
  command = plan
  variables {
    rules = [{ api_groups = ["*"], resources = ["kustomizations"] }]
  }
  expect_failures = [var.rules]
}

run "rejects_secrets" {
  command = plan
  variables {
    rules = [{ api_groups = [""], resources = ["Secrets"] }]
  }
  expect_failures = [var.rules]
}

run "rejects_system_groups" {
  command = plan
  variables {
    group = "system:masters"
  }
  expect_failures = [var.group]
}

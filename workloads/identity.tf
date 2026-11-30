resource "kubernetes_service_account_v1" "server" {
  metadata {
    name      = "server"
    namespace = kubernetes_namespace_v1.lab.metadata[0].name
  }
}


resource "kubernetes_service_account_v1" "client" {
  metadata {
    name      = "client"
    namespace = kubernetes_namespace_v1.lab.metadata[0].name
  }
}

resource "kubernetes_cluster_role_binding_v1" "server_auth_delegator" {
  metadata {
    name = "wi-lab-server-auth-delegator"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "system:auth-delegator"
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.server.metadata[0].name
    namespace = kubernetes_service_account_v1.server.metadata[0].namespace
  }
}

resource "kubernetes_role_v1" "hr_snapshot_reader" {
  metadata {
    name      = "hr-snapshot-reader"
    namespace = kubernetes_service_account_v1.server.metadata[0].namespace
  }

  rule {
    api_groups = ["hr.wi-lab.io"]
    resources  = ["snapshots"]
    verbs      = ["get"]
  }
}

resource "kubernetes_role_binding_v1" "client_hr_snapshot_reader" {
  metadata {
    name      = "client-hr-snapshot-reader"
    namespace = kubernetes_role_v1.hr_snapshot_reader.metadata[0].namespace
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.hr_snapshot_reader.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.client.metadata[0].name
    namespace = kubernetes_service_account_v1.client.metadata[0].namespace
  }
}

variable "server_image" {
  type = string
}

resource "kind_load" "server" {
  cluster_name = data.terraform_remote_state.cluster.outputs.name
  image        = var.server_image
}

resource "kubernetes_deployment_v1" "server" {
  metadata {
    name      = "hr-server"
    namespace = kubernetes_namespace_v1.lab.metadata[0].name
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "hr-server"
      }
    }

    template {
      metadata {
        # Must match the selector labels above
        labels = {
          app = "hr-server"
        }
      }

      spec {
        service_account_name = kubernetes_service_account_v1.server.metadata[0].name

        container {
          name              = "server"
          image             = kind_load.server.image
          image_pull_policy = "Never"

          port {
            container_port = 8080
          }

          # Downward API
          env {
            name = "POD_NAMESPACE"
            value_from {
              field_ref {
                field_path = "metadata.namespace"
              }
            }
          }
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "server" {
  metadata {
    name      = "hr-server"
    namespace = kubernetes_namespace_v1.lab.metadata[0].name
  }

  spec {
    selector = {
      app = "hr-server"
    }

    port {
      port        = 80
      target_port = 8080
    }
  }
}

variable "client_image" {
  type = string
}

resource "kind_load" "client" {
  cluster_name = data.terraform_remote_state.cluster.outputs.name
  image        = var.client_image
}

resource "kind_load" "busybox" {
  cluster_name = data.terraform_remote_state.cluster.outputs.name
  image        = "busybox:1.37"
}

resource "kubernetes_pod_v1" "client" {
  metadata {
    name      = "reconciler"
    namespace = kubernetes_namespace_v1.lab.metadata[0].name
  }

  spec {
    service_account_name = kubernetes_service_account_v1.client.metadata[0].name

    init_container {
      name    = "seed-state"
      image   = kind_load.busybox.image
      image_pull_policy = "Never"
      command = ["sh", "-c", "test -f /state/app.json || echo '[]' > /state/app.json"]

      security_context {
        run_as_user  = 65532
        run_as_group = 65532
      }

      volume_mount {
        name       = "state"
        mount_path = "/state"
      }
    }

    container {
      name              = "reconciler"
      image             = kind_load.client.image
      image_pull_policy = "Never"

      args = [
        "-hr-url", "http://${kubernetes_service_v1.server.metadata[0].name}.${kubernetes_namespace_v1.lab.metadata[0].name}.svc/snapshot",
        "-token-file", "/var/run/secrets/tokens/hr-server",
        "-interval", "30s",
        "-app", "/etc/reconcile/state/app.json",
        "-policy", "/etc/reconcile/policy.json",
        "-apply",
      ]

      volume_mount {
        name       = "hr-token"
        mount_path = "/var/run/secrets/tokens"
        read_only  = true
      }

      volume_mount {
        name       = "state"
        mount_path = "/etc/reconcile/state"
      }
    }

    volume {
      name = "hr-token"
      projected {
        sources {
          service_account_token {
            audience           = "hr-server"
            expiration_seconds = 600
            path               = "hr-server"
          }
        }
      }
    }

    volume {
      name = "state"
      empty_dir {}
    }
  }
}

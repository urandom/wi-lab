terraform {
  required_providers {
    kind = {
      source = "tehcyx/kind"
    }
  }
}

resource "kind_cluster" "cluster" {
  name            = "wi-test"
  wait_for_ready  = true
  kubeconfig_path = pathexpand("~/.kube/wi-test")

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"
    }
  }
}

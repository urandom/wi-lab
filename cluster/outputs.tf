output "kubeconfig_path" {
  value = kind_cluster.cluster.kubeconfig_path
}


output "context" {
  value = kind_cluster.cluster.context_name
}

output "name" {
  value = kind_cluster.cluster.name
}

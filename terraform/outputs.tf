output "namespace" {
  description = "Namespace приложения"
  value       = kubernetes_namespace.stand["main"].metadata[0].name
}

output "canary_namespace" {
  description = "Namespace canary-развёртывания"
  value       = kubernetes_namespace.stand["canary"].metadata[0].name
}

output "config_map" {
  description = "ConfigMap с параметрами варианта"
  value       = kubernetes_config_map.params["main"].metadata[0].name
}

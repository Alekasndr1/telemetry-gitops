locals {
  slug = "${var.student_id}-v${var.variant}"

  labels = {
    "org.bstu.course"  = "RSIOT"
    "org.bstu.variant" = var.variant
    "org.bstu.slug"    = local.slug
  }

  # Основной namespace (rolling update) и namespace canary-развёртывания.
  environments = {
    main   = var.namespace
    canary = "${var.namespace}-canary"
  }
}

resource "kubernetes_namespace" "stand" {
  for_each = local.environments

  metadata {
    name   = each.value
    labels = local.labels
  }
}

# Параметры варианта. Deployment получает ключи как переменные окружения.
resource "kubernetes_config_map" "params" {
  for_each = local.environments

  metadata {
    name      = "${var.app}-params"
    namespace = kubernetes_namespace.stand[each.key].metadata[0].name
    labels    = local.labels
  }

  data = {
    SERVICE_NAME      = var.app
    PORT              = tostring(var.app_port)
    REPLICAS          = tostring(var.replicas)
    ALERT_THRESHOLD_C = tostring(var.alert_threshold_c)
    STU_ID            = var.student_id
    STU_VARIANT       = var.variant
  }
}

resource "kubernetes_resource_quota" "stand" {
  for_each = local.environments

  metadata {
    name      = "${var.app}-quota"
    namespace = kubernetes_namespace.stand[each.key].metadata[0].name
    labels    = local.labels
  }

  spec {
    hard = {
      pods              = "12"
      "requests.cpu"    = "1"
      "requests.memory" = "1Gi"
    }
  }
}

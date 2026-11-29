variable "kubeconfig_path" {
  type        = string
  description = "Путь к kubeconfig"
  default     = "~/.kube/config"
}

variable "kube_context" {
  type        = string
  description = "Контекст kubectl кластера kind"
  default     = "kind-gitops-lab-v06"
}

variable "state_passphrase" {
  type        = string
  description = "Парольная фраза шифрования state (переменная окружения TF_VAR_state_passphrase)"
  sensitive   = true

  validation {
    condition     = length(var.state_passphrase) >= 16
    error_message = "Парольная фраза должна содержать не менее 16 символов."
  }
}

variable "namespace" {
  type        = string
  description = "Namespace варианта"
  default     = "gitops06"
}

variable "app" {
  type        = string
  description = "Имя приложения"
  default     = "telemetry"
}

variable "app_port" {
  type        = number
  description = "Порт приложения"
  default     = 8086
}

variable "replicas" {
  type        = number
  description = "Число реплик приложения"
  default     = 3
}

variable "alert_threshold_c" {
  type        = number
  description = "Порог температуры для признака alert"
  default     = 30
}

variable "student_id" {
  type    = string
  default = "230237"
}

variable "variant" {
  type    = string
  default = "06"
}

variable "argo_rollouts_chart_version" {
  type    = string
  default = "2.43.12"
}

variable "ingress_nginx_chart_version" {
  type    = string
  default = "4.15.1"
}

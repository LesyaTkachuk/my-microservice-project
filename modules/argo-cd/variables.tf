variable "name" {
  description = "Назва Helm-релізу"
  type        = string
  default     = "argo-cd"
}

variable "namespace" {
  description = "K8s namespace для Argo CD"
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "Версія Argo CD чарта"
  type        = string
  default     = "5.51.6" 
}

variable "github_username" {
  type      = string
  sensitive = true
  description = "Git username"
}

variable "github_password" {
  type      = string
  sensitive = true
  description = "Git password or token"
}
variable "ecr_name" {
  description = "Назва ECR репозиторію"
  type        = string
}

variable "scan_on_push" {
  description = "Чи виконувати сканування при завантаженні образу"
  type        = bool
  default     = true
}
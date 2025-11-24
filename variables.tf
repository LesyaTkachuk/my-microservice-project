variable "github_username" {
  type        = string
  sensitive   = true
  description = "Git username"
}

variable "github_password" {
  type        = string
  sensitive   = true
  description = "Git password or token"
}

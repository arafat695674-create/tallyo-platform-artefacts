variable "environment" {
  type        = string
  description = "Environment name (staging | production)."
}

variable "image" {
  type        = string
  description = "Immutable container image reference (registry/repo:tag)."
}

variable "cpu" {
  type    = number
  default = 256
}

variable "memory" {
  type    = number
  default = 512
}

variable "desired_count" {
  type    = number
  default = 2
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnets (provided by the network stack)."
}

variable "security_group_ids" {
  type = list(string)
}

variable "target_group_arn" {
  type        = string
  description = "ALB target group created by the network stack."
}

variable "execution_role_arn" {
  type = string
}

variable "monthly_budget_usd" {
  type        = number
  description = "Guardrail: alert when forecast spend for this environment exceeds this."
}

variable "budget_alert_email" {
  type = string
}

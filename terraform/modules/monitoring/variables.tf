variable "project_name" {
  type = string
}

variable "alert_email" {
  description = "Email address that receives operational alerts"
  type        = string
}

variable "idle_minutes" {
  description = "Minutes with no incoming requests before an email is sent (multiple of 5)"
  type        = number
  default     = 60

  validation {
    condition     = var.idle_minutes >= 5 && var.idle_minutes % 5 == 0
    error_message = "idle_minutes must be a multiple of 5 and at least 5."
  }
}

variable "log_retention_days" {
  type    = number
  default = 7
}

variable "name" { type = string }
variable "cluster_name" { type = string }
variable "service_name" { type = string }
variable "alb_arn_suffix" {
  description = "ALB 'arn_suffix' — e.g. app/my-alb/1234abcd..."
  type        = string
}
variable "target_group_blue_arn_suffix" { type = string }

variable "alarm_5xx_threshold" {
  description = "5xx errors per minute before deploy is gated."
  type        = number
  default     = 5
}

variable "alarm_p95_latency_seconds" {
  type    = number
  default = 1.5
}

variable "alert_emails" {
  type    = list(string)
  default = []
}

variable "tags" {
  type    = map(string)
  default = {}
}

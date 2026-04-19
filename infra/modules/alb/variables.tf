variable "name" { type = string }
variable "vpc_id" { type = string }
variable "public_subnet_ids" { type = list(string) }
variable "certificate_arn" { type = string }
variable "target_port" {
  type    = number
  default = 3000
}
variable "health_check_path" {
  type    = string
  default = "/healthz"
}

variable "deregistration_delay" {
  description = "Seconds ALB waits for in-flight requests to drain. ~= p95 + buffer. Default 60s per community consensus; raise if you have long-poll endpoints."
  type        = number
  default     = 60
}
variable "enable_deletion_protection" {
  type    = bool
  default = true
}
variable "access_logs_bucket" {
  type    = string
  default = ""
}
variable "tags" {
  type    = map(string)
  default = {}
}

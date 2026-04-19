variable "name" { type = string }
variable "cluster_name" { type = string }
variable "service_name" { type = string }
variable "codedeploy_role_arn" { type = string }
variable "listener_https_arn" { type = string }
variable "target_group_blue_name" { type = string }
variable "target_group_green_name" { type = string }

variable "deployment_config" {
  description = "Canary config, e.g. CodeDeployDefault.ECSLinear10PercentEvery1Minutes"
  type        = string
  default     = "CodeDeployDefault.ECSLinear10PercentEvery1Minutes"
}

variable "termination_wait_minutes" {
  description = "How long the old (blue) task set sticks around after a successful swap. Enables quick rollback."
  type        = number
  default     = 10
}

variable "alarm_names" {
  description = "CloudWatch alarm names that should stop/roll back a deploy if triggered."
  type        = list(string)
  default     = []
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "name" {
  type        = string
  description = "Cluster name prefix."
}

variable "service_name" { type = string }
variable "vpc_id" { type = string }
variable "private_subnet_ids" { type = list(string) }
variable "alb_security_group_id" { type = string }
variable "target_group_blue_arn" { type = string }

variable "image" {
  type        = string
  description = "Fully qualified ECR image (repo:tag). Used for initial registration only; CodeDeploy manages updates."
}

variable "container_port" {
  type    = number
  default = 3000
}

variable "health_check_path" {
  type    = string
  default = "/healthz"
}

variable "cpu" {
  type    = number
  default = 512
}

variable "memory" {
  type    = number
  default = 1024
}

variable "cpu_architecture" {
  type    = string
  default = "X86_64"
}

variable "desired_count" {
  type    = number
  default = 2
}

variable "autoscaling_min" {
  type    = number
  default = 2
}

variable "autoscaling_max" {
  type    = number
  default = 10
}

variable "fargate_base_count" {
  type    = number
  default = 1
}

variable "fargate_weight" {
  type    = number
  default = 1
}

variable "fargate_spot_weight" {
  type    = number
  default = 0
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "enable_execute_command" {
  type    = bool
  default = false
}

variable "task_execution_role_arn" { type = string }
variable "task_role_arn" { type = string }

variable "env_vars" {
  type    = map(string)
  default = {}
}

variable "secrets" {
  description = "Map of env-var-name -> Secrets Manager/SSM ARN."
  type        = map(string)
  default     = {}
}

variable "tags" {
  type    = map(string)
  default = {}
}

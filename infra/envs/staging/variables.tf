variable "project" {
  type    = string
  default = "accelerator"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "region" {
  type    = string
  default = "eu-west-1"
}

variable "azs" {
  type    = list(string)
  default = ["eu-west-1a", "eu-west-1b"]
}

variable "vpc_cidr" {
  type    = string
  default = "10.10.0.0/16"
}

variable "single_nat_gateway" {
  type    = bool
  default = true
}

variable "service_name" {
  type    = string
  default = "api"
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
  default = 256
}

variable "memory" {
  type    = number
  default = 512
}

variable "desired_count" {
  type    = number
  default = 1
}

variable "autoscaling_min" {
  type    = number
  default = 1
}

variable "autoscaling_max" {
  type    = number
  default = 3
}

variable "fargate_spot_weight" {
  type    = number
  default = 4
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.small"
}

variable "acm_certificate_arn" {
  description = "ACM cert in the same region as the ALB."
  type        = string
}

variable "initial_image_tag" {
  description = "Seed image tag for first apply. CodeDeploy takes over afterwards."
  type        = string
  default     = "bootstrap"
}

variable "deployment_config" {
  type    = string
  default = "CodeDeployDefault.ECSLinear10PercentEvery1Minutes"
}

variable "alert_emails" {
  type    = list(string)
  default = []
}

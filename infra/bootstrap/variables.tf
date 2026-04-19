variable "project" {
  description = "Project name used to prefix state bucket and lock table."
  type        = string
  default     = "accelerator"
}

variable "region" {
  description = "AWS region for state resources."
  type        = string
  default     = "eu-west-1"
}

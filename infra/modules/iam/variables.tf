variable "name" { type = string }

variable "secret_arns" {
  description = "Secrets Manager / SSM ARNs that task_execution role may read."
  type        = list(string)
  default     = []
}

variable "task_inline_policies" {
  description = "Inline IAM policies attached to the task role."
  type = list(object({
    name   = string
    policy = string
  }))
  default = []
}

variable "tags" {
  type    = map(string)
  default = {}
}

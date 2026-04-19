variable "name" {
  type        = string
  description = "VPC name prefix."
}

variable "cidr" {
  type        = string
  description = "Primary CIDR block, e.g. 10.0.0.0/16."
}

variable "region" {
  type        = string
  description = "AWS region (used for endpoints)."
}

variable "azs" {
  type        = list(string)
  description = "Availability zones. 2 minimum for HA."
}

variable "single_nat_gateway" {
  type        = bool
  default     = false
  description = "Cost optimization. Set true for dev, false for prod."
}

variable "enable_s3_endpoint" {
  type    = bool
  default = true
}

variable "enable_interface_endpoints" {
  description = "Create interface endpoints for ECR, Logs, Secrets, STS. Pays ~$0.01/hr/AZ each; break-even vs NAT at ~a few hundred GB/mo of image pulls."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  type    = bool
  default = true
}

variable "flow_log_retention_days" {
  type    = number
  default = 30
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "aws_region" {
  description = "Region for the provider (Route 53 itself is global)"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Project prefix used in tags"
  type        = string
  default     = "ecolink"
}

variable "domain_name" {
  description = "Domain whose DNS is hosted in Route 53 (registrar stays Vietnix)"
  type        = string
  default     = "ecolink.id.vn"
}

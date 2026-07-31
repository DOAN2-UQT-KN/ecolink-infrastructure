variable "aws_region" {
  description = "AWS region for the state bucket"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Project prefix used in default bucket name"
  type        = string
  default     = "ecolink"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name. Leave empty to use <project>-tfstate-<account_id>"
  type        = string
  default     = ""
}

variable "state_key" {
  description = "Default state object key for the main EC2/k3s stack (informational output)"
  type        = string
  default     = "prod/ec2-k3s/terraform.tfstate"
}

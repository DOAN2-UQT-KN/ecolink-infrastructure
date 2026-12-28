variable "aws_region" {
  description = "Region of the k3s node"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Project prefix, same as the main stack"
  type        = string
  default     = "ecolink"
}

variable "image" {
  description = "Public image built by ecolink-server (.github/workflows/risk-training.yml)"
  type        = string
  default     = "uqtri/risk-training:latest"
}

variable "api_url" {
  description = "Public API the job reads its data from and posts its result to"
  type        = string
  default     = "https://api.ecolink.id.vn"
}

variable "cpu" {
  description = "Fargate CPU units (1024 = 1 vCPU)"
  type        = number
  default     = 4096
}

variable "memory" {
  description = "Fargate memory in MiB; 4 vCPU needs at least 8192"
  type        = number
  default     = 8192
}

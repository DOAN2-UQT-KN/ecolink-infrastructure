variable "aws_region" {
  description = "AWS region for the production EC2 + k3s node"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Name prefix for AWS resources"
  type        = string
  default     = "ecolink"
}

variable "instance_type" {
  description = "EC2 instance type (4 vCPU / 16 GB recommended for full stack)"
  type        = string
  default     = "t3.xlarge"
}

variable "root_volume_size_gb" {
  description = "Root EBS volume size (GiB)"
  type        = number
  default     = 40
}

variable "data_volume_size_gb" {
  description = "Extra EBS volume for k3s / PVC data (GiB)"
  type        = number
  default     = 50
}

variable "ssh_key_name" {
  description = "Existing EC2 key pair name for SSH"
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "CIDR allowed to SSH (port 22). Prefer your IP/32."
  type        = string
}

variable "argocd_repo_url" {
  description = "Git URL of ecolink-argocd (root app-of-apps)"
  type        = string
  default     = "https://github.com/DOAN2-UQT-KN/ecolink-argocd.git"
}

variable "argocd_repo_revision" {
  description = "Git revision for ecolink-argocd"
  type        = string
  default     = "main"
}

variable "letsencrypt_email" {
  description = "Email for Let's Encrypt ClusterIssuer registration"
  type        = string
}

variable "argocd_host" {
  description = "Hostname for ArgoCD ingress"
  type        = string
  default     = "argocd.ecolink.id.vn"
}

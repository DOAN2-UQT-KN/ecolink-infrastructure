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
  description = "EC2 instance type. t3a.large (2 vCPU / 8 GB, ~$69/mo in ap-southeast-1) fits the stack once chart CPU requests total < ~1.5 vCPU"
  type        = string
  default     = "t3a.large"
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

variable "domain_name" {
  description = "Apex domain hosted in Route 53 (zone created by infra/dns)"
  type        = string
  default     = "ecolink.id.vn"
}

variable "dns_subdomains" {
  description = "Public subdomains pointed at the EIP (argocd_host is added automatically). Never add db."
  type        = list(string)
  default     = ["api"]
}

variable "dns_ttl" {
  description = "TTL (seconds) for the A records; low so a rebuilt node is reachable quickly"
  type        = number
  default     = 300
}

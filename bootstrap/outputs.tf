output "state_bucket_name" {
  description = "S3 bucket for Terraform remote state — set as GitHub Secret TF_STATE_BUCKET"
  value       = aws_s3_bucket.terraform_state.id
}

output "state_bucket_arn" {
  description = "ARN of the state bucket"
  value       = aws_s3_bucket.terraform_state.arn
}

output "state_key" {
  description = "Suggested state key for the main stack"
  value       = var.state_key
}

output "aws_region" {
  description = "Region where the bucket was created"
  value       = var.aws_region
}

output "backend_config_hcl" {
  description = "Paste into infra/backend.hcl or pass to terraform init -backend-config"
  value       = <<-EOT
    bucket       = "${aws_s3_bucket.terraform_state.id}"
    key          = "${var.state_key}"
    region       = "${var.aws_region}"
    encrypt      = true
    use_lockfile = true
  EOT
}

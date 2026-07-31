output "elastic_ip" {
  description = "Elastic IP — point Vietnix A records (@, api, argocd) here"
  value       = aws_eip.k3s.public_ip
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.k3s.id
}

output "ssh_command" {
  description = "SSH into the k3s node (replace key path)"
  value       = "ssh -i ~/.ssh/<your-key>.pem ubuntu@${aws_eip.k3s.public_ip}"
}

output "argocd_url" {
  description = "ArgoCD UI (after DNS + TLS)"
  value       = "https://${var.argocd_host}"
}

output "bootstrap_log" {
  description = "Cloud-init / bootstrap log on the instance"
  value       = "ssh ubuntu@${aws_eip.k3s.public_ip} 'sudo tail -f /var/log/ecolink-bootstrap.log'"
}

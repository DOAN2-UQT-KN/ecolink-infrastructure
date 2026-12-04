# Long-lived hosted zone. Create once, then set these name servers at Vietnix.
# Never destroy: a recreated zone gets a different NS set, which means another
# manual registrar change. Records pointing at the EC2 EIP live in the main
# stack (../dns.tf) so they follow every apply/destroy of the node.
resource "aws_route53_zone" "main" {
  name    = var.domain_name
  comment = "${var.project_name} public zone (managed by Terraform, infra/dns)"

  lifecycle {
    prevent_destroy = true
  }
}

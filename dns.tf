# Records for the k3s node. The hosted zone itself lives in ./dns (separate
# state, never destroyed); here we only look it up and point records at the EIP,
# so every apply updates DNS automatically and destroy removes the records.

data "aws_route53_zone" "main" {
  name         = var.domain_name
  private_zone = false
}

locals {
  # Apex + every public hostname served by Traefik on this node.
  dns_hostnames = toset(distinct(concat(
    [var.domain_name],
    [for s in var.dns_subdomains : "${s}.${var.domain_name}"],
    [var.argocd_host],
  )))
}

resource "aws_route53_record" "k3s" {
  for_each = local.dns_hostnames

  zone_id         = data.aws_route53_zone.main.zone_id
  name            = each.value
  type            = "A"
  ttl             = var.dns_ttl
  records         = [aws_eip.k3s.public_ip]
  allow_overwrite = true
}

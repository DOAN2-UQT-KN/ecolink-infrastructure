output "zone_id" {
  description = "Route 53 hosted zone ID"
  value       = aws_route53_zone.main.zone_id
}

output "name_servers" {
  description = "Set these 4 name servers for the domain in the Vietnix portal (one-time)"
  value       = aws_route53_zone.main.name_servers
}

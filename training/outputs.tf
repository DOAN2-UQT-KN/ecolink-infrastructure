output "helm_values" {
  description = "Values for `training` in the incident-service chart"
  value = {
    cluster        = aws_ecs_cluster.training.name
    taskDefinition = aws_ecs_task_definition.training.family
    subnets        = join(",", data.aws_subnets.default.ids)
    securityGroup  = aws_security_group.training.id
  }
}

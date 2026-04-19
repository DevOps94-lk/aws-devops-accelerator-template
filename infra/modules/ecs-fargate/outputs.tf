output "cluster_name" { value = aws_ecs_cluster.this.name }
output "cluster_arn" { value = aws_ecs_cluster.this.arn }
output "service_name" { value = aws_ecs_service.this.name }
output "task_definition_arn" { value = aws_ecs_task_definition.this.arn }
output "task_definition_family" { value = aws_ecs_task_definition.this.family }
output "service_security_group_id" { value = aws_security_group.service.id }
output "log_group_name" { value = aws_cloudwatch_log_group.app.name }

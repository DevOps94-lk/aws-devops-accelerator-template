output "alb_dns_name" { value = module.alb.alb_dns_name }
output "ecr_repository_url" { value = module.ecr.repository_url }
output "ecs_cluster_name" { value = module.ecs.cluster_name }
output "ecs_service_name" { value = module.ecs.service_name }
output "codedeploy_application" { value = module.codedeploy.application_name }
output "codedeploy_deployment_group" { value = module.codedeploy.deployment_group_name }
output "task_execution_role_arn" { value = module.iam.task_execution_role_arn }
output "task_role_arn" { value = module.iam.task_role_arn }
output "log_group_name" { value = module.ecs.log_group_name }
output "db_secret_arn" {
  value     = module.rds.secret_arn
  sensitive = true
}

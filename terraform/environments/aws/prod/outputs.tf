# AWS Prod Environment Outputs

output "vpc_id" {
  description = "VPC ID"
  value       = module.aws_infrastructure.vpc_id
}

output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = module.aws_infrastructure.ecr_repository_url
}

output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = module.aws_infrastructure.ecs_cluster_name
}

output "app_url" {
  description = "Application URL"
  value       = module.aws_infrastructure.app_url
}

output "alb_dns_name" {
  description = "ALB DNS name"
  value       = module.aws_infrastructure.alb_dns_name
}

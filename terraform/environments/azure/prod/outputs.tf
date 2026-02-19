# Azure Prod Environment Outputs

output "resource_group_name" {
  description = "Resource group name"
  value       = module.azure_infrastructure.resource_group_name
}

output "acr_login_server" {
  description = "ACR login server"
  value       = module.azure_infrastructure.acr_login_server
}

output "app_url" {
  description = "Application URL"
  value       = module.azure_infrastructure.app_url
}

output "container_app_fqdn" {
  description = "Container App FQDN"
  value       = module.azure_infrastructure.container_app_fqdn
}

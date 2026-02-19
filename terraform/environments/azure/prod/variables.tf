# Azure Prod Environment Variables

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "multicloud-app"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "azure_region" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "vnet_cidr" {
  description = "VNet CIDR block"
  type        = string
  default     = "10.1.0.0/16"
}

variable "app_port" {
  description = "Application port"
  type        = number
  default     = 8080
}

variable "health_check_path" {
  description = "Health check path"
  type        = string
  default     = "/health"
}

variable "acr_sku" {
  description = "Azure Container Registry SKU"
  type        = string
  default     = "Standard"
}

variable "container_cpu" {
  description = "Container CPU cores"
  type        = number
  default     = 1.0
}

variable "container_memory" {
  description = "Container memory"
  type        = string
  default     = "2Gi"
}

variable "min_replicas" {
  description = "Minimum replicas"
  type        = number
  default     = 2
}

variable "max_replicas" {
  description = "Maximum replicas"
  type        = number
  default     = 10
}

variable "image_tag" {
  description = "Docker image tag"
  type        = string
  default     = "latest"
}

# Azure Production Environment

terraform {
  required_version = ">= 1.0"

  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "yourterraformstate"
    container_name       = "tfstate"
    key                  = "multicloud-app/azure/prod/terraform.tfstate"
  }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

module "azure_infrastructure" {
  source = "../../../modules/azure"

  project_name      = var.project_name
  environment       = var.environment
  azure_region      = var.azure_region
  vnet_cidr         = var.vnet_cidr
  app_port          = var.app_port
  health_check_path = var.health_check_path
  acr_sku           = var.acr_sku
  container_cpu     = var.container_cpu
  container_memory  = var.container_memory
  min_replicas      = var.min_replicas
  max_replicas      = var.max_replicas
  image_tag         = var.image_tag

  environment_variables = [
    {
      name  = "ENVIRONMENT"
      value = var.environment
    },
    {
      name  = "LOG_LEVEL"
      value = "info"
    }
  ]

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Pipeline    = "Jenkins"
    CostCenter  = "production"
  }
}

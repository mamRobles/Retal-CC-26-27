terraform {
  # >= 1.11: variables efímeras y argumentos write-only (*_wo).
  required_version = ">= 1.11"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }

  # Configuración PARCIAL: los valores se inyectan en el init con -backend-config=backend.hcl.
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id

  # Los resource providers se registran a mano (az provider register). En el hito 4 la
  # identidad del pipeline tendrá permisos mínimos y no podrá registrarlos.
  resource_provider_registrations = "none"
}
terraform {
  required_version = ">= 1.6"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id

  # En 5.x ya es el valor por defecto; se deja explícito para que coincida con infra/
  # (los resource providers se registran a mano con az provider register).
  resource_provider_registrations = "none"
}
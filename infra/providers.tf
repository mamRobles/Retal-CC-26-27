terraform {
  required_version = ">= 1.6"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }

  # Configuración PARCIAL: los valores se inyectan en el init con -backend-config=backend.hcl.
  # El bloque backend no admite variables, y así los nombres de la cuenta no quedan en Git.
  backend "azurerm" {}
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id

  # Los resource providers ya están registrados en la suscripción (lo hizo el bootstrap).
  # En el hito 4 la identidad del pipeline tendrá permisos mínimos y NO podrá registrarlos,
  # así que desactivamos el registro automático desde ya.
  resource_provider_registrations = "none"
}
# Los módulos no configuran el provider (lo hereda de la raíz);
# solo declaran qué plugin y qué versión necesitan.
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
  }
}
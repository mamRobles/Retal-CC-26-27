locals {
  name_prefix = "${var.project}-${var.env}"

  tags = {
    project    = var.project
    env        = var.env
    managed_by = "terraform"
  }
}

# Resource group de la APLICACIÓN (separado del de estado, rg-retales-tfstate).
# Todo lo demás colgará de él, así que destroy lo vacía y lo elimina entero.
resource "azurerm_resource_group" "app" {
  name     = "rg-${local.name_prefix}"
  location = var.location
  tags     = local.tags
}
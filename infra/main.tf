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

module "network" {
  source = "./modules/network"

  name_prefix         = local.name_prefix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name # referencia: la red espera al RG
  tags                = local.tags

  vnet_address_space             = var.vnet_address_space
  public_subnet_cidr             = var.public_subnet_cidr
  private_subnet_cidr            = var.private_subnet_cidr
  admin_ip_cidr                  = var.admin_ip_cidr
  postgres_private_dns_zone_name = var.postgres_private_dns_zone_name
}
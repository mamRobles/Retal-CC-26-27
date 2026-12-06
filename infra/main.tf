locals {
  name_prefix = "${var.project}-${var.env}"
  name_suffix = substr(sha1(var.subscription_id), 0, 6) # nombres únicos globales, estable entre destroy/apply

  tags = {
    project    = var.project
    env        = var.env
    managed_by = "terraform"
  }
}

# Resource group de la APLICACIÓN (separado del de estado, rg-retales-tfstate).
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

# Key Vault + secretos write-only + identidad de la VM con permiso de solo lectura.
module "secrets" {
  source = "./modules/secrets"

  name_prefix         = local.name_prefix
  name_suffix         = local.name_suffix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags

  secrets_version = var.secrets_version

  # Mapa efímero: nunca se guarda en el plan ni en el estado.
  secret_values = {
    "db-admin-password"         = var.db_admin_password
    "retales-db-password"       = var.db_retales_password
    "materiales-db-password"    = var.db_materiales_password
    "retales-secret-key"        = var.retales_secret_key
    "materiales-secret-key"     = var.materiales_secret_key
    "service-token"             = var.service_token
    "django-superuser-password" = var.django_superuser_password
  }
}

module "database" {
  source = "./modules/database"

  name_prefix         = local.name_prefix
  name_suffix         = local.name_suffix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags

  # Ambos outputs salen de recursos "finales" de la red (subred delegada y ENLACE DNS):
  # el servidor espera a que la zona esté enlazada a la VNet sin depends_on.
  delegated_subnet_id = module.network.private_subnet_id
  private_dns_zone_id = module.network.private_dns_zone_id

  sku_name         = var.db_sku_name
  storage_mb       = var.db_storage_mb
  db_names         = var.db_names
  admin_login      = var.db_admin_login
  admin_password   = var.db_admin_password # efímera → administrator_password_wo
  password_version = var.secrets_version
}
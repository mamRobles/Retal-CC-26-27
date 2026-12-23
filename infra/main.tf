locals {
  name_prefix       = "${var.project}-${var.env}"
  materiales_prefix = "materiales-${var.env}"
  name_suffix       = substr(sha1(var.subscription_id), 0, 6) # nombres únicos globales, estable entre destroy/apply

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
  materiales_subnet_cidr         = var.materiales_subnet_cidr
  private_subnet_cidr            = var.private_subnet_cidr
  admin_ip_cidr                  = var.admin_ip_cidr
  postgres_private_dns_zone_name = var.postgres_private_dns_zone_name
}

# Key Vault + secretos write-only + identidad de la VM con permiso de solo lectura.
# Un Key Vault y una identidad por servicio: cada VM solo puede leer los suyos.
module "secrets_retales" {
  source = "./modules/secrets"

  name_prefix         = local.name_prefix
  name_suffix         = local.name_suffix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags

  secrets_version = var.secrets_version
  secret_names    = ["db-admin-password", "db-password", "secret-key", "service-token", "django-superuser-password"]

  # Mapa efímero: nunca se guarda en el plan ni en el estado.
  secret_values = {
    "db-admin-password"         = var.db_retales_admin_password
    "db-password"               = var.db_retales_password
    "secret-key"                = var.retales_secret_key
    "service-token"             = var.service_token
    "django-superuser-password" = var.django_superuser_password
  }
}

module "secrets_materiales" {
  source = "./modules/secrets"

  name_prefix         = local.materiales_prefix
  name_suffix         = local.name_suffix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags

  secrets_version = var.secrets_version
  secret_names    = ["db-admin-password", "db-password", "secret-key", "service-token"]

  secret_values = {
    "db-admin-password" = var.db_materiales_admin_password
    "db-password"       = var.db_materiales_password
    "secret-key"        = var.materiales_secret_key
    "service-token"     = var.service_token # el mismo que retales: es la clave que comparten
  }
}

# Un servidor PostgreSQL por servicio (database per service).
module "database_retales" {
  source = "./modules/database"

  name_prefix         = local.name_prefix
  name_suffix         = local.name_suffix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags

  # Ambos outputs salen de recursos "finales" de la red (subred delegada y ENLACE DNS).
  delegated_subnet_id = module.network.private_subnet_id
  private_dns_zone_id = module.network.private_dns_zone_id

  sku_name         = var.db_sku_name
  storage_mb       = var.db_storage_mb
  db_names         = ["retales_db"]
  admin_login      = var.db_admin_login
  admin_password   = var.db_retales_admin_password # efímera → administrator_password_wo
  password_version = var.secrets_version
}

module "database_materiales" {
  source = "./modules/database"

  name_prefix         = local.materiales_prefix
  name_suffix         = local.name_suffix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags

  delegated_subnet_id = module.network.private_subnet_id
  private_dns_zone_id = module.network.private_dns_zone_id

  sku_name         = var.db_sku_name
  storage_mb       = var.db_storage_mb
  db_names         = ["materiales_db"]
  admin_login      = var.db_admin_login
  admin_password   = var.db_materiales_admin_password
  password_version = var.secrets_version
}
# Una VM por servicio. Entre ellas solo hay una llamada HTTP: retales → materiales:8000.
module "compute_retales" {
  source = "./modules/compute"

  name_prefix         = local.name_prefix
  name_suffix         = local.name_suffix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags

  subnet_id         = module.network.public_subnet_id # sale de la asociación NSG: la NIC espera al NSG
  public_ip_enabled = true
  vm_size           = var.vm_size
  admin_username    = var.vm_admin_username
  ssh_public_key    = file(pathexpand(var.ssh_public_key_path))

  # Identidad y URIs de los secretos (no sus valores): la VM espera a que existan.
  identity_id        = module.secrets_retales.vm_identity_id
  identity_client_id = module.secrets_retales.vm_identity_client_id
  secret_uris        = module.secrets_retales.secret_uris

  # Host y nombre de la base: la VM espera a que existan servidor y base.
  db_host       = module.database_retales.fqdn
  db_admin_user = module.database_retales.admin_login
  db_name       = module.database_retales.databases["retales_db"]
  db_user       = "retales_user"

  app_image = var.retales_image
  image_tag = var.image_tag
  app_port  = 80
  workers   = var.retales_workers
  extra_env = {
    MICROSERVICE_URL          = "http://${module.compute_materiales.private_ip}:8000"
    DJANGO_SUPERUSER_USERNAME = var.django_superuser_username
    DJANGO_SUPERUSER_EMAIL    = var.django_superuser_email
  }
}

module "compute_materiales" {
  source = "./modules/compute"

  name_prefix         = local.materiales_prefix
  name_suffix         = local.name_suffix
  location            = azurerm_resource_group.app.location
  resource_group_name = azurerm_resource_group.app.name
  tags                = local.tags

  subnet_id         = module.network.materiales_subnet_id
  public_ip_enabled = false
  vm_size           = var.vm_size
  admin_username    = var.vm_admin_username
  ssh_public_key    = file(pathexpand(var.ssh_public_key_path))

  identity_id        = module.secrets_materiales.vm_identity_id
  identity_client_id = module.secrets_materiales.vm_identity_client_id
  secret_uris        = module.secrets_materiales.secret_uris

  db_host       = module.database_materiales.fqdn
  db_admin_user = module.database_materiales.admin_login
  db_name       = module.database_materiales.databases["materiales_db"]
  db_user       = "materiales_user"

  app_image = var.materiales_image
  image_tag = var.image_tag
  app_port  = 8000
  workers   = var.materiales_workers
}
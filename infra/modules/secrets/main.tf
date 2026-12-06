data "azurerm_client_config" "current" {}

locals {
  # Conjunto ESTÁTICO: for_each no puede iterar sobre un valor efímero (Terraform no lo
  # guarda, así que no podría saber qué instancias existen). Los valores se buscan por clave.
  secret_names = toset([
    "db-admin-password",
    "retales-db-password",
    "materiales-db-password",
    "retales-secret-key",
    "materiales-secret-key",
    "service-token",
    "django-superuser-password",
  ])
}

resource "azurerm_key_vault" "this" {
  name                = "kv-${var.name_prefix}-${var.name_suffix}" # 21 caracteres con retales-dev
  location            = var.location
  resource_group_name = var.resource_group_name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard" # sin cuota fija; céntimos por operación

  rbac_authorization_enabled = true  # permisos con roles de Azure, no con access policies
  soft_delete_retention_days = 7     # mínimo permitido
  purge_protection_enabled   = false # para poder purgar en destroy y reutilizar el nombre

  tags = var.tags
}

# value_wo: el valor viaja a Azure en el apply y Terraform lo descarta (ni plan ni estado).
# value_wo_version: lo único que se guarda; al subirlo, Terraform vuelve a escribir el valor.
resource "azurerm_key_vault_secret" "this" {
  for_each = local.secret_names

  name             = each.key
  key_vault_id     = azurerm_key_vault.this.id # referencia → espera al vault
  value_wo         = var.secret_values[each.key]
  value_wo_version = var.secrets_version
  tags             = var.tags
}

# Identidad de la VM (se usará en el módulo compute). Asignada por el usuario: existe
# antes que la VM, así el rol se puede conceder (y propagar) antes de que arranque.
resource "azurerm_user_assigned_identity" "vm" {
  name                = "id-${var.name_prefix}-vm"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

# Mínimo privilegio: la VM solo LEE secretos y solo de ESTE vault.
resource "azurerm_role_assignment" "vm_secrets_user" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.vm.principal_id
  principal_type       = "ServicePrincipal" # evita fallos por replicación de una identidad recién creada
}
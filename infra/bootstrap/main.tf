# Identidad con la que estás autenticada (tu usuario de az login).
data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "tfstate" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_storage_account" "tfstate" {
  name                     = var.storage_account_name
  resource_group_name      = azurerm_resource_group.tfstate.name # referencia → arista del grafo
  location                 = azurerm_resource_group.tfstate.location
  account_tier             = "Standard"
  account_replication_type = "LRS" # la réplica más barata; suficiente para un estado de prácticas

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false # ningún contenedor puede ser anónimo

  blob_properties {
    versioning_enabled = true # cada escritura del estado guarda la versión anterior (deshacer)
  }

  tags = var.tags
}

resource "azurerm_storage_container" "tfstate" {
  name                  = var.container_name
  storage_account_id    = azurerm_storage_account.tfstate.id
  container_access_type = "private"
}

# RBAC: con use_azuread_auth = true el backend accede con tu identidad de Entra ID, no con la
# clave de la cuenta, así que necesitas un rol de "plano de datos" sobre los blobs.
# Ser Owner de la suscripción NO basta: Owner gestiona el recurso, pero no lee/escribe blobs.
resource "azurerm_role_assignment" "state_blob_contributor" {
  scope                = azurerm_storage_account.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Permiso de plano de datos para que Terraform (tu usuario) escriba los secretos del Key Vault
# del proyecto. Vive aquí, y no en infra/, por dos motivos:
#  1. Ciclo de vida: el Key Vault se destruye entre sesiones, pero este rol no; así cada
#     apply de infra/ empieza con el permiso ya propagado (sin carrera de propagación RBAC).
#  2. Scope de suscripción: el vault aún no existe cuando se crea el rol, y su nombre puede
#     cambiar; el permiso se hereda hacia abajo a cualquier vault de la suscripción.
# Soy Owner de la suscripción: podría concederme este rol en cualquier momento, así que no
# gano privilegio real (Owner no lee secretos por sí solo, pero sí puede autoasignárselo).
resource "azurerm_role_assignment" "kv_secrets_officer" {
  scope                = "/subscriptions/${data.azurerm_client_config.current.subscription_id}"
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}
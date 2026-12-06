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
  storage_account_id    = azurerm_storage_account.tfstate.id # azurerm 4.x: sustituye a storage_account_name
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
# Identidad de GitHub Actions. Vive aquí para sobrevivir al destroy de infra/.
resource "azurerm_user_assigned_identity" "github" {
  name                = "id-retales-github"
  location            = azurerm_resource_group.tfstate.location
  resource_group_name = azurerm_resource_group.tfstate.name
  tags                = var.tags
}

# Azure solo acepta tokens de este repositorio y de la rama main (sin contraseña).
resource "azurerm_federated_identity_credential" "github_main" {
  name                      = "github-main"
  user_assigned_identity_id = azurerm_user_assigned_identity.github.id
  issuer                    = "https://token.actions.githubusercontent.com"
  audience                  = ["api://AzureADTokenExchange"]
  subject                   = var.github_oidc_subject
}

# terraform plan: leer los recursos, sin poder modificarlos.
resource "azurerm_role_assignment" "github_reader" {
  scope                = "/subscriptions/${var.subscription_id}"
  role_definition_name = "Reader"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
  principal_type       = "ServicePrincipal"
}

# terraform plan: leer el estado remoto, sin poder escribirlo.
resource "azurerm_role_assignment" "github_state_reader" {
  scope                = azurerm_storage_container.tfstate.id
  role_definition_name = "Storage Blob Data Reader"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
  principal_type       = "ServicePrincipal"
}

# Rol a medida para desplegar: solo ejecutar comandos en una VM.
# Se asignará en infra/, limitado al resource group de la aplicación.
resource "azurerm_role_definition" "deploy" {
  name        = "Retales Deploy"
  scope       = "/subscriptions/${var.subscription_id}"
  description = "Permite a GitHub Actions desplegar contenedores en las VMs."

  permissions {
    actions = ["Microsoft.Compute/virtualMachines/runCommand/action"]
  }
}
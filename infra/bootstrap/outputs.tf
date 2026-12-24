output "resource_group_name" {
  value = azurerm_resource_group.tfstate.name
}

output "storage_account_name" {
  value = azurerm_storage_account.tfstate.name
}

output "container_name" {
  value = azurerm_storage_container.tfstate.name
}

# Contenido listo para copiar en infra/backend.hcl (configuración parcial del backend).
output "backend_hcl" {
  value = <<-EOT
    subscription_id      = "${var.subscription_id}"
    resource_group_name  = "${azurerm_resource_group.tfstate.name}"
    storage_account_name = "${azurerm_storage_account.tfstate.name}"
    container_name       = "${azurerm_storage_container.tfstate.name}"
    key                  = "${var.state_key}"
    use_azuread_auth     = true
  EOT
}
output "github_client_id" {
  description = "client_id de la identidad de GitHub Actions."
  value       = azurerm_user_assigned_identity.github.client_id
}
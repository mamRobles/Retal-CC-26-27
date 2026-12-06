output "key_vault_name" {
  description = "Nombre del Key Vault."
  value       = azurerm_key_vault.this.name
}

output "key_vault_uri" {
  description = "URI del Key Vault (https://<nombre>.vault.azure.net/)."
  value       = azurerm_key_vault.this.vault_uri
}

output "vm_identity_id" {
  description = "ID de recurso de la identidad de la VM."
  value       = azurerm_user_assigned_identity.vm.id
}

output "vm_identity_client_id" {
  description = "client_id de la identidad (lo usa la VM al pedir token al IMDS)."
  value       = azurerm_user_assigned_identity.vm.client_id
}

# Direcciones de los secretos (NO sus valores). Quien las use espera a que existan.
output "secret_uris" {
  description = "URI sin versión de cada secreto, por nombre."
  value       = { for name, s in azurerm_key_vault_secret.this : name => s.versionless_id }
}
output "resource_group_name" {
  description = "Resource group de la aplicación."
  value       = azurerm_resource_group.app.name
}

output "key_vault_name" {
  description = "Nombre del Key Vault con los secretos de la aplicación."
  value       = module.secrets.key_vault_name
}

output "db_host" {
  description = "FQDN privado del PostgreSQL Flexible Server (solo resuelve dentro de la VNet)."
  value       = module.database.fqdn
}
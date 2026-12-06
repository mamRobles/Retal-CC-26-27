output "server_id" {
  description = "ID del Flexible Server."
  value       = azurerm_postgresql_flexible_server.this.id
}

output "server_name" {
  description = "Nombre del Flexible Server."
  value       = azurerm_postgresql_flexible_server.this.name
}

output "fqdn" {
  description = "FQDN privado del servidor."
  value       = azurerm_postgresql_flexible_server.this.fqdn
}

output "admin_login" {
  description = "Usuario administrador."
  value       = azurerm_postgresql_flexible_server.this.administrator_login
}

output "database_names" {
  description = "Bases de datos creadas."
  value       = sort([for db in azurerm_postgresql_flexible_server_database.this : db.name])
}
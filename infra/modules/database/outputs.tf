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

# Sale de los recursos de base de datos: quien lo use espera a que existan.
output "databases" {
  description = "Bases de datos creadas (clave = valor = nombre)."
  value       = { for k, db in azurerm_postgresql_flexible_server_database.this : k => db.name }
}
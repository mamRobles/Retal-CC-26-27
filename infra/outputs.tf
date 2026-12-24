output "resource_group_name" {
  description = "Resource group de la aplicación."
  value       = azurerm_resource_group.app.name
}

output "key_vault_names" {
  description = "Nombre del Key Vault de cada servicio."
  value = {
    retales    = module.secrets_retales.key_vault_name
    materiales = module.secrets_materiales.key_vault_name
  }
}

output "db_hosts" {
  description = "FQDN privado del PostgreSQL de cada servicio (solo resuelve dentro de la VNet)."
  value = {
    retales    = module.database_retales.fqdn
    materiales = module.database_materiales.fqdn
  }
}

output "public_ip" {
  description = "IP pública de la VM."
  value       = module.compute_retales.public_ip
}

output "app_url" {
  description = "URL pública de la aplicación."
  value       = "http://${module.compute_retales.fqdn}"
}

output "ssh_command" {
  description = "Comando para entrar en la VM (solo desde admin_ip_cidr)."
  value       = "ssh ${var.vm_admin_username}@${module.compute_retales.fqdn}"
}
output "public_ip" {
  description = "IP pública de la VM (null si no tiene)."
  value       = one(azurerm_public_ip.this[*].ip_address)
}

output "fqdn" {
  description = "FQDN público de la VM (null si no tiene)."
  value       = one(azurerm_public_ip.this[*].fqdn)
}

output "private_ip" {
  description = "IP privada de la VM."
  value       = azurerm_network_interface.this.private_ip_address
}

output "vm_name" {
  description = "Nombre de la VM."
  value       = azurerm_linux_virtual_machine.this.name
}
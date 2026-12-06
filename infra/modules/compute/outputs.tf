output "public_ip" {
  description = "IP pública de la VM."
  value       = azurerm_public_ip.this.ip_address
}

output "fqdn" {
  description = "FQDN público de la VM."
  value       = azurerm_public_ip.this.fqdn
}

output "vm_name" {
  description = "Nombre de la VM."
  value       = azurerm_linux_virtual_machine.this.name
}
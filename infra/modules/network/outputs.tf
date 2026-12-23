output "vnet_id" {
  description = "ID de la VNet."
  value       = azurerm_virtual_network.this.id
}

output "vnet_name" {
  description = "Nombre de la VNet."
  value       = azurerm_virtual_network.this.name
}

# Sale de la ASOCIACIÓN (mismo valor que azurerm_subnet.public.id): quien lo use
# (la NIC de la VM) esperará a que la subred tenga NSG. Dependencia por referencia.
output "public_subnet_id" {
  description = "ID de la subred pública, ya protegida por el NSG."
  value       = azurerm_subnet_network_security_group_association.public.subnet_id
}
output "materiales_subnet_id" {
  description = "ID de la subred de materiales, ya protegida por su NSG."
  value       = azurerm_subnet_network_security_group_association.materiales.subnet_id
}

output "private_subnet_id" {
  description = "ID de la subred privada delegada a PostgreSQL."
  value       = azurerm_subnet.private.id
}

# Sale del ENLACE (mismo valor que azurerm_private_dns_zone.postgres.id): el Flexible
# Server esperará a que la zona esté enlazada a la VNet, como exige Azure. Sin depends_on.
output "private_dns_zone_id" {
  description = "ID de la zona DNS privada de PostgreSQL, ya enlazada a la VNet."
  value       = azurerm_private_dns_zone_virtual_network_link.postgres.private_dns_zone_id
}

output "nsg_name" {
  description = "Nombre del NSG público (útil para el experimento de drift)."
  value       = azurerm_network_security_group.public.name
}
variable "name_prefix" {
  description = "Prefijo de nombres (p. ej. retales-dev)."
  type        = string
}

variable "location" {
  description = "Región de Azure."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group donde se crean los recursos de red."
  type        = string
}

variable "tags" {
  description = "Etiquetas comunes."
  type        = map(string)
}

variable "vnet_address_space" {
  description = "Espacio de direcciones de la VNet."
  type        = list(string)
}

variable "public_subnet_cidr" {
  description = "CIDR de la subred pública (VM)."
  type        = string
}

variable "materiales_subnet_cidr" {
  description = "CIDR de la subred de la VM de materiales (sin IP pública)."
  type        = string
}

variable "private_subnet_cidr" {
  description = "CIDR de la subred privada delegada a PostgreSQL Flexible Server."
  type        = string
}

variable "admin_ip_cidr" {
  description = "Única IP/CIDR con acceso SSH (22)."
  type        = string
}

variable "postgres_private_dns_zone_name" {
  description = "Nombre de la zona DNS privada para PostgreSQL Flexible Server."
  type        = string
}
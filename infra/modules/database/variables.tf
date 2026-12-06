variable "name_prefix" {
  description = "Prefijo de nombres (p. ej. retales-dev)."
  type        = string
}

variable "name_suffix" {
  description = "Sufijo estable para el nombre global del servidor."
  type        = string
}

variable "location" {
  description = "Región de Azure."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group donde se crea el servidor."
  type        = string
}

variable "tags" {
  description = "Etiquetas comunes."
  type        = map(string)
}

variable "delegated_subnet_id" {
  description = "Subred delegada a Microsoft.DBforPostgreSQL/flexibleServers."
  type        = string
}

variable "private_dns_zone_id" {
  description = "Zona DNS privada (ya enlazada a la VNet)."
  type        = string
}

variable "postgres_version" {
  description = "Versión mayor de PostgreSQL."
  type        = string
  default     = "17"
}

variable "sku_name" {
  description = "SKU del servidor."
  type        = string
}

variable "storage_mb" {
  description = "Almacenamiento en MB."
  type        = number
}

variable "db_names" {
  description = "Bases de datos a crear."
  type        = set(string)
}

variable "admin_login" {
  description = "Usuario administrador."
  type        = string
}

variable "admin_password" {
  description = "Contraseña del administrador (write-only)."
  type        = string
  sensitive   = true
  ephemeral   = true
}

variable "password_version" {
  description = "Versión de la contraseña; al cambiarla se reescribe en el servidor."
  type        = number
}
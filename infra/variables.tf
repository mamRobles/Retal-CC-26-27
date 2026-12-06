variable "subscription_id" {
  description = "ID de la suscripción de Azure for Students."
  type        = string
}

variable "location" {
  description = "Región de Azure (UE, por RGPD)."
  type        = string
  default     = "spaincentral"

  validation {
    condition     = contains(["spaincentral", "italynorth", "polandcentral", "germanywestcentral"], var.location)
    error_message = "Usa una región de la UE permitida por Azure for Students."
  }
}

variable "project" {
  description = "Nombre corto del proyecto (prefijo de los recursos)."
  type        = string
  default     = "retales"
}

variable "env" {
  description = "Entorno (etiqueta y sufijo de nombres)."
  type        = string
  default     = "dev"
}

# ── Red ──────────────────────────────────────────────────────────────
variable "vnet_address_space" {
  description = "Espacio de direcciones de la VNet."
  type        = list(string)
  default     = ["10.20.0.0/16"]
}

variable "public_subnet_cidr" {
  description = "CIDR de la subred pública (VM)."
  type        = string
  default     = "10.20.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR de la subred privada (PostgreSQL Flexible Server)."
  type        = string
  default     = "10.20.2.0/24"
}

variable "admin_ip_cidr" {
  description = "Tu IP pública en notación CIDR (recomendado /32). Única origen permitido para SSH."
  type        = string

  validation {
    condition     = can(cidrhost(var.admin_ip_cidr, 0)) && !endswith(var.admin_ip_cidr, "/0")
    error_message = "Debe ser un CIDR válido y no puede abrir SSH a todo Internet (/0)."
  }
}

variable "postgres_private_dns_zone_name" {
  description = "Zona DNS privada para PostgreSQL Flexible Server con integración en VNet."
  type        = string
  default     = "retales.private.postgres.database.azure.com"

  validation {
    condition = (
      endswith(var.postgres_private_dns_zone_name, ".postgres.database.azure.com")
      && !startswith(var.postgres_private_dns_zone_name, "privatelink.")
    )
    error_message = "Debe terminar en .postgres.database.azure.com y no empezar por privatelink. (eso es para Private Endpoints)."
  }
}
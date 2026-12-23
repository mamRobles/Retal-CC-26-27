variable "name_prefix" {
  description = "Prefijo de nombres (p. ej. retales-dev)."
  type        = string

  validation {
    # "kv-" + prefijo + "-" + sufijo(6) ≤ 24 caracteres (límite de Key Vault).
    condition     = length(var.name_prefix) <= 14
    error_message = "El prefijo no puede pasar de 14 caracteres (nombre del Key Vault ≤ 24)."
  }
}

variable "name_suffix" {
  description = "Sufijo estable para nombres globalmente únicos."
  type        = string
}

variable "location" {
  description = "Región de Azure."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group donde se crean los recursos."
  type        = string
}

variable "tags" {
  description = "Etiquetas comunes."
  type        = map(string)
}

variable "secrets_version" {
  description = "Versión de los secretos write-only; al cambiarla se reescriben."
  type        = number
}

variable "secret_names" {
  description = "Nombres de los secretos del servicio."
  type        = set(string)
}

variable "secret_values" {
  description = "Valores de los secretos, indexados por nombre del secreto."
  type        = map(string)
  sensitive   = true
  ephemeral   = true
}
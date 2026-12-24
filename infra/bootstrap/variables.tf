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

variable "resource_group_name" {
  description = "Resource group dedicado al estado (separado del de la aplicación)."
  type        = string
  default     = "rg-retales-tfstate"
}

variable "storage_account_name" {
  description = "Nombre GLOBALMENTE único del Storage Account (3-24 caracteres, minúsculas y dígitos)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Solo minúsculas y dígitos, entre 3 y 24 caracteres."
  }
}

variable "container_name" {
  description = "Contenedor de blobs donde se guardará el estado."
  type        = string
  default     = "tfstate"
}

variable "state_key" {
  description = "Nombre del blob de estado del proyecto principal."
  type        = string
  default     = "retales.tfstate"
}

variable "tags" {
  description = "Etiquetas comunes."
  type        = map(string)
  default = {
    project    = "retales"
    env        = "shared"
    managed_by = "terraform"
  }
}
variable "github_oidc_subject" {
  description = "Subject del token OIDC de GitHub Actions (repo y rama main)."
  type        = string

  validation {
    condition     = can(regex("^repo:.+/.+:ref:refs/heads/main$", var.github_oidc_subject))
    error_message = "Debe tener la forma repo:<dueño>/<repo>:ref:refs/heads/main."
  }
}
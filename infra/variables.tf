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
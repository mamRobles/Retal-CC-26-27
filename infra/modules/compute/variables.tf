variable "name_prefix" {
  description = "Prefijo de nombres (p. ej. retales-dev)."
  type        = string
}

variable "name_suffix" {
  description = "Sufijo estable (etiqueta DNS globalmente única)."
  type        = string
}

variable "location" {
  description = "Región de Azure."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group de la VM."
  type        = string
}

variable "tags" {
  description = "Etiquetas comunes."
  type        = map(string)
}

variable "subnet_id" {
  description = "Subred pública (ya protegida por el NSG)."
  type        = string
}

variable "vm_size" {
  description = "Tamaño de la VM."
  type        = string
}

variable "admin_username" {
  description = "Usuario administrador."
  type        = string
}

variable "ssh_public_key" {
  description = "Contenido de la clave pública SSH."
  type        = string
}

variable "identity_id" {
  description = "ID de recurso de la identidad asignada por el usuario."
  type        = string
}

variable "identity_client_id" {
  description = "client_id de la identidad (para pedir token al IMDS)."
  type        = string
}

variable "secret_uris" {
  description = "URI sin versión de cada secreto del Key Vault, por nombre."
  type        = map(string)
}

variable "db_host" {
  description = "FQDN privado del Flexible Server."
  type        = string
}

variable "db_admin_user" {
  description = "Usuario administrador de PostgreSQL."
  type        = string
}
variable "db_name" {
  description = "Base de datos del servicio."
  type        = string
}

variable "db_user" {
  description = "Usuario de PostgreSQL del servicio (lo crea db-init)."
  type        = string
}

variable "public_ip_enabled" {
  description = "Si la VM tiene IP pública y FQDN."
  type        = bool
}

variable "app_port" {
  description = "Puerto de la VM en el que se publica el contenedor."
  type        = number
}

variable "app_image" {
  description = "Imagen del servicio (sin etiqueta)."
  type        = string
}

variable "image_tag" {
  description = "Etiqueta con la que arranca una VM recién creada."
  type        = string
}

variable "workers" {
  description = "Workers de gunicorn."
  type        = number
}

variable "extra_env" {
  description = "Configuración NO secreta propia de un solo servicio."
  type        = map(string)
  default     = {}
}
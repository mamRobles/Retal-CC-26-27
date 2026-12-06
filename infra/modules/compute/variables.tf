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

variable "databases" {
  description = "Bases de datos creadas (deben incluir retales_db y materiales_db)."
  type        = map(string)

  validation {
    condition     = contains(keys(var.databases), "retales_db") && contains(keys(var.databases), "materiales_db")
    error_message = "Faltan las bases retales_db o materiales_db."
  }
}

variable "retales_image" {
  description = "Imagen de retales (sin etiqueta)."
  type        = string
}

variable "materiales_image" {
  description = "Imagen de materiales (sin etiqueta)."
  type        = string
}

variable "image_tag" {
  description = "Etiqueta de las imágenes."
  type        = string
}

variable "retales_workers" {
  description = "Workers de gunicorn de retales."
  type        = number
}

variable "materiales_workers" {
  description = "Workers de gunicorn de materiales."
  type        = number
}

variable "django_superuser_username" {
  description = "Usuario del superusuario de Django."
  type        = string
}

variable "django_superuser_email" {
  description = "Email del superusuario de Django."
  type        = string
}
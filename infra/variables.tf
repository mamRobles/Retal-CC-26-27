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

variable "materiales_subnet_cidr" {
  description = "CIDR de la subred de la VM de materiales (sin IP pública)."
  type        = string
  default     = "10.20.3.0/24"
}
variable "private_subnet_cidr" {
  description = "CIDR de la subred privada (PostgreSQL Flexible Server)."
  type        = string
  default     = "10.20.2.0/24"
}

variable "admin_ip_cidr" {
  description = "Tu IP pública en notación CIDR (recomendado /32). Único origen permitido para SSH."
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

# ── Base de datos ────────────────────────────────────────────────────
variable "db_admin_login" {
  description = "Usuario administrador del Flexible Server (no secreto)."
  type        = string
  default     = "retalesadmin"

  validation {
    condition = (
      can(regex("^[a-z][a-z0-9_]{0,62}$", var.db_admin_login))
      && !startswith(var.db_admin_login, "pg_")
      && !contains(["azure_superuser", "azure_pg_admin", "admin", "administrator", "root", "guest", "public"], var.db_admin_login)
    )
    error_message = "Minúsculas/dígitos/_ empezando por letra, sin prefijo pg_ y sin nombres reservados de Azure."
  }
}

variable "db_sku_name" {
  description = "SKU del Flexible Server."
  type        = string
  default     = "B_Standard_B1ms"
}

variable "db_storage_mb" {
  description = "Almacenamiento del Flexible Server en MB."
  type        = number
  default     = 32768
}

variable "db_names" {
  description = "Bases de datos a crear (una por servicio)."
  type        = set(string)
  default     = ["retales_db", "materiales_db"]
}

# ── Secretos: efímeros (nunca en plan ni estado) ─────────────────────
variable "secrets_version" {
  description = "Súbelo (2, 3...) para rotar: Terraform reescribe los secretos write-only."
  type        = number
  default     = 1
}

variable "db_retales_admin_password" {
  description = "Contraseña del administrador del PostgreSQL de retales."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.db_retales_admin_password) >= 16 && can(regex("[A-Z]", var.db_retales_admin_password)) && can(regex("[a-z]", var.db_retales_admin_password)) && can(regex("[0-9]", var.db_retales_admin_password)) && !can(regex("[/+=]", var.db_retales_admin_password))
    error_message = "Mínimo 16 caracteres con mayúsculas, minúsculas y dígitos, sin / + =."
  }
}

variable "db_materiales_admin_password" {
  description = "Contraseña del administrador del PostgreSQL de materiales."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.db_materiales_admin_password) >= 16 && can(regex("[A-Z]", var.db_materiales_admin_password)) && can(regex("[a-z]", var.db_materiales_admin_password)) && can(regex("[0-9]", var.db_materiales_admin_password)) && !can(regex("[/+=]", var.db_materiales_admin_password))
    error_message = "Mínimo 16 caracteres con mayúsculas, minúsculas y dígitos, sin / + =."
  }
}

variable "db_retales_password" {
  description = "Contraseña de retales_user."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.db_retales_password) >= 16 && can(regex("[A-Z]", var.db_retales_password)) && can(regex("[a-z]", var.db_retales_password)) && can(regex("[0-9]", var.db_retales_password)) && !can(regex("[/+=]", var.db_retales_password))
    error_message = "Mínimo 16 caracteres con mayúsculas, minúsculas y dígitos, sin / + =."
  }
}

variable "db_materiales_password" {
  description = "Contraseña de materiales_user."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.db_materiales_password) >= 16 && can(regex("[A-Z]", var.db_materiales_password)) && can(regex("[a-z]", var.db_materiales_password)) && can(regex("[0-9]", var.db_materiales_password)) && !can(regex("[/+=]", var.db_materiales_password))
    error_message = "Mínimo 16 caracteres con mayúsculas, minúsculas y dígitos, sin / + =."
  }
}

variable "retales_secret_key" {
  description = "SECRET_KEY de Django (retales)."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.retales_secret_key) >= 50
    error_message = "Mínimo 50 caracteres (recomendación de Django)."
  }
}

variable "materiales_secret_key" {
  description = "SECRET_KEY de Django (materiales)."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.materiales_secret_key) >= 50
    error_message = "Mínimo 50 caracteres (recomendación de Django)."
  }
}

variable "service_token" {
  description = "Token compartido entre servicios (cabecera X-Service-Token)."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.service_token) >= 32
    error_message = "Mínimo 32 caracteres."
  }
}

variable "django_superuser_password" {
  description = "Contraseña del superusuario de Django (retales)."
  type        = string
  sensitive   = true
  ephemeral   = true

  validation {
    condition     = length(var.django_superuser_password) >= 12
    error_message = "Mínimo 12 caracteres."
  }
}

# ── Cómputo ──────────────────────────────────────────────────────────
variable "vm_size" {
  description = "Tamaño de la VM (reserva si no hay capacidad: Standard_B2als_v2)."
  type        = string
  default     = "Standard_B2ats_v2"
}

variable "vm_admin_username" {
  description = "Usuario administrador de la VM (solo acceso por clave SSH)."
  type        = string
  default     = "azureuser"

  validation {
    condition     = !contains(["admin", "administrator", "root", "guest", "user", "test"], var.vm_admin_username)
    error_message = "Azure no permite ese nombre de usuario."
  }
}

variable "ssh_public_key_path" {
  description = "Ruta a tu clave pública SSH (no es secreta)."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "retales_image" {
  description = "Imagen de retales en GHCR (sin etiqueta)."
  type        = string
  default     = "ghcr.io/mamrobles/retales"
}

variable "materiales_image" {
  description = "Imagen de materiales en GHCR (sin etiqueta)."
  type        = string
  default     = "ghcr.io/mamrobles/materiales"
}

variable "image_tag" {
  description = "Etiqueta de ambas imágenes (en el hito 4: sha-<commit> desde el pipeline)."
  type        = string
  default     = "latest"
}

variable "retales_workers" {
  description = "Workers de gunicorn de retales (1 GiB de RAM: pocos)."
  type        = number
  default     = 2

  validation {
    condition     = var.retales_workers >= 1
    error_message = "Al menos 1 worker."
  }
}

variable "materiales_workers" {
  description = "Workers de gunicorn de materiales."
  type        = number
  default     = 1

  validation {
    condition     = var.materiales_workers >= 1
    error_message = "Al menos 1 worker."
  }
}

variable "django_superuser_username" {
  description = "Usuario del superusuario de Django (no secreto)."
  type        = string
  default     = "admin"
}

variable "django_superuser_email" {
  description = "Email del superusuario de Django (obligatorio para createsuperuser --noinput)."
  type        = string
  default     = "admin@example.com"
}
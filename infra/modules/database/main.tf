resource "azurerm_postgresql_flexible_server" "this" {
  name                = "psql-${var.name_prefix}-${var.name_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  version             = var.postgres_version
  sku_name            = var.sku_name
  storage_mb          = var.storage_mb
  # Sin "zone": Azure elige una; fijarla puede fallar si esa zona no tiene capacidad.

  # Acceso privado: inyectado en la subred delegada, resuelto por la zona DNS privada.
  delegated_subnet_id           = var.delegated_subnet_id
  private_dns_zone_id           = var.private_dns_zone_id
  public_network_access_enabled = false

  administrator_login               = var.admin_login
  administrator_password_wo         = var.admin_password
  administrator_password_wo_version = var.password_version

  backup_retention_days        = 7
  geo_redundant_backup_enabled = false
  auto_grow_enabled            = false

  tags = var.tags

  # Azure asigna la zona al crear el servidor (no la fijamos). Sin esto, cada plan
  # propondría "zone = X -> null": un drift falso que rompería plan -detailed-exitcode.
  lifecycle {
    ignore_changes = [zone]
  }
}

# SSL obligatorio declarado en código: si alguien lo apaga en el portal, plan lo detecta.
resource "azurerm_postgresql_flexible_server_configuration" "require_secure_transport" {
  name      = "require_secure_transport"
  server_id = azurerm_postgresql_flexible_server.this.id
  value     = "on"
}

resource "azurerm_postgresql_flexible_server_database" "this" {
  for_each = var.db_names

  name      = each.key
  server_id = azurerm_postgresql_flexible_server.this.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}
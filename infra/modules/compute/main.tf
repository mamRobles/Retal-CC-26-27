# IP pública separada de la VM: si la VM se reemplaza (infraestructura inmutable),
# la IP y el FQDN se conservan.
resource "azurerm_public_ip" "this" {
  name                = "pip-${var.name_prefix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "${var.name_prefix}-${var.name_suffix}" # <label>.<región>.cloudapp.azure.com
  # Sin "zones": sin zona fija (requisito de Azure for Students en este proyecto).
  tags = var.tags
}

resource "azurerm_network_interface" "this" {
  name                = "nic-${var.name_prefix}-vm"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.this.id
  }
}

resource "azurerm_linux_virtual_machine" "this" {
  name                  = "vm-${var.name_prefix}"
  location              = var.location
  resource_group_name   = var.resource_group_name
  size                  = var.vm_size
  network_interface_ids = [azurerm_network_interface.this.id]
  # Sin "zone".

  admin_username                  = var.admin_username
  disable_password_authentication = true

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  # La VM se autentica ante el Key Vault con esta identidad (sin credenciales en disco).
  identity {
    type         = "UserAssigned"
    identity_ids = [var.identity_id]
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS" # el más barato
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server" # Gen2
    version   = "latest"
  }

  # cloud-init: SOLO datos no secretos (URIs de secretos, hosts, imágenes...).
  # Cambiar custom_data reemplaza la VM → despliegue inmutable.
  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    identity_client_id        = var.identity_client_id
    secret_uris               = var.secret_uris
    app_fqdn                  = azurerm_public_ip.this.fqdn
    db_host                   = var.db_host
    db_admin_user             = var.db_admin_user
    retales_db_name           = var.databases["retales_db"]
    materiales_db_name        = var.databases["materiales_db"]
    retales_image             = var.retales_image
    materiales_image          = var.materiales_image
    image_tag                 = var.image_tag
    retales_workers           = var.retales_workers
    materiales_workers        = var.materiales_workers
    django_superuser_username = var.django_superuser_username
    django_superuser_email    = var.django_superuser_email
    compose_b64               = filebase64("${path.module}/files/compose.prod.yaml")
    db_init_b64               = filebase64("${path.module}/files/db-init.sql")
    start_b64                 = filebase64("${path.module}/files/start.sh")
  }))

  tags = var.tags
}
# Hito 3: Infraestructura como código con Terraform

La infraestructura de Retales en Azure for students (región `spaincentral`) está descrita con **Terraform**. El código define el estado final que se quiere, y Terraform calcula y ejecuta los pasos necesarios para llegar a él.

## Arquitectura

```mermaid
flowchart LR
    U[Internet] -->|80| PIP[IP pública + FQDN]
    subgraph RG[rg-retales-dev]
        subgraph VNET[VNet 10.20.0.0/16]
            subgraph PUB[Subred pública 10.20.1.0/24 · NSG]
                VM[VM Ubuntu<br/>Docker Compose<br/>retales + materiales]
            end
            subgraph PRIV[Subred privada 10.20.2.0/24]
                DB[(PostgreSQL<br/>Flexible Server)]
            end
        end
        KV[Key Vault]
    end
    PIP --> VM
    VM -->|5432 SSL| DB
    VM -->|identidad administrada| KV
```

- **Red:** una VNet con una subred pública para la VM y otra privada delegada a PostgreSQL, una tabla de rutas y un NSG con mínimo privilegio.
- **Cómputo:** una VM Linux que al arrancar (cloud-init) instala Docker y levanta los contenedores publicados en GHCR.
- **Persistencia:** PostgreSQL Flexible Server gestionado, sin acceso público y resuelto por una zona DNS privada, con una el patrón database per service.
- **Secretos:** un Key Vault guarda las contraseñas y claves. La VM las lee al arrancar con su identidad administrada, que solo tiene permiso de lectura sobre ese vault.

## Estructura del código

```
infra/
├── bootstrap/          # Se aplica una sola vez: almacenamiento del estado remoto
├── modules/
│   ├── network/        # VNet, subredes, NSG, rutas, DNS privado
│   ├── secrets/        # Key Vault, secretos, identidad de la VM
│   ├── database/       # PostgreSQL Flexible Server y bases de datos
│   └── compute/        # IP pública, NIC, VM y cloud-init
├── main.tf             # Une los módulos
├── variables.tf
├── outputs.tf
└── providers.tf        # Proveedor azurerm ~> 5.0 y backend remoto
```

Cada módulo es un componente reutilizable con sus propios `main.tf`, `variables.tf` y `outputs.tf`. Los módulos se conectan pasándose referencias (por ejemplo, la VM recibe el ID de la subred desde `module.network`), así que Terraform deduce solo el orden de creación (el grafo de recursos) sin necesidad de `depends_on`.

## Estado remoto

El fichero de estado se guarda en un Storage Account de Azure creado aparte por `infra/bootstrap/`. Esa cuenta no permite acceso anónimo. 

## Secretos

- Los secretos solo existen como **variables** marcadas como `sensitive` y `ephemeral`, y sus valores están en `terraform.tfvars`, que está excluido de Git.
- Se envían a Azure mediante argumentos *write-only* (`value_wo`, `administrator_password_wo`), por lo que **no quedan guardados ni en el plan ni en el estado**.
- La VM no recibe ningún secreto en su configuración: solo recibe las direcciones de los secretos en el Key Vault.

## Despliegue

```bash
# 1. Estado remoto (una sola vez) — desde infra/bootstrap/
cp terraform.tfvars.example terraform.tfvars   # rellenar subscription_id
terraform init && terraform apply
terraform output -raw backend_hcl > ../backend.hcl

# 2. Infraestructura — desde infra/
cp terraform.tfvars.example terraform.tfvars   # rellenar subscription_id y admin_ip_cidr
{
  for v in db_admin_password db_retales_password db_materiales_password service_token django_superuser_password; do
    printf '%s = "%s"\n' "$v" "$(openssl rand -base64 32 | tr -d '/+=\n')"
  done
  for v in retales_secret_key materiales_secret_key; do
    printf '%s = "%s"\n' "$v" "$(openssl rand -base64 64 | tr -d '/+=\n')"
  done
} >> terraform.tfvars && chmod 600 terraform.tfvars
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan
terraform apply tfplan
terraform output app_url
```

La aplicación tarda unos minutos en responder después del `apply`, mientras cloud-init instala Docker y arranca los contenedores.

## Patrón Reconciler

1. **Estado deseado:** tras `terraform apply`, la infraestructura coincide con el código.
   <!-- CAPTURA: salida de terraform apply / reglas del NSG en el portal -->
2. **Drift:** se modifica a mano una regla del NSG desde el portal de Azure.
   <!-- CAPTURA: regla modificada en el portal -->
3. **Observación:** `terraform plan` detecta la diferencia entre el código y la realidad.
   <!-- TRAZA: salida de terraform plan -->
4. **Reconciliación:** `terraform apply` devuelve el NSG al estado definido en el código.
   <!-- TRAZA: salida de terraform apply -->

## Destrucción

Para no consumir crédito entre sesiones, la infraestructura se destruye desde `infra/`. El bootstrap no se toca, así que el estado remoto se conserva.

```bash
terraform destroy
```

<!-- TRAZA: salida final de terraform destroy ("Destroy complete!") -->

## Decisiones y limitaciones

- **Sin zona de disponibilidad fija:** el tamaño de VM elegido no está disponible en todas las zonas para la suscripción de Azure for Students.
- **Infraestructura inmutable:** cambiar la configuración de la VM (imagen, compose, scripts) la reemplaza entera en vez de modificarla. La IP pública y el FQDN se conservan porque son recursos separados.
- **Recursos fuera del temario,** usados porque los exigen Azure o la seguridad de los secretos: `for_each`, variables efímeras, argumentos *write-only*, identidad administrada y `templatefile` para generar el cloud-init.
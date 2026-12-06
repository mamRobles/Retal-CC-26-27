# Hito 3: Infraestructura como código con Terraform

La infraestructura de Retales en Azure for students (región `spaincentral`) está descrita con **Terraform**. El código define el estado final que se quiere, y Terraform calcula y ejecuta los pasos necesarios para llegar a él.

## Arquitectura

Explicación sobre inconsistencia con Cloud native en el subapartado.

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

### Pero Mar... esto no es cloud native... ¿¿dónde quedó el nist????

Ya sé que esto no es cloud native, pero tengo solo 100$ de créditos y me renta más desplegarlo sobre el equivalente de un IaaS porque hacer dos servidores flexible para los dos servidores sql y hacer dos vms costaría el doble de créditos durante ejecución y esto no es ni siquiera el despliegue continuo aún. El diseño es cloud native, el despliegue no porque no soy rica. Además, existe Azure Container Apps, pero NO PUEDO USARLO PORQUE ES KUBERNETES. ¿Entonces qué? Me tengo que aguantar con esto.

### Pero Mar... el cloud... native......

Ya, ya, ya lo sé. Yo tampoco estoy contenta. Lo voy a cambiar para el hito 4. Hasta entonces se va a quedar así. Para el hito 4 usará Azure Container Apps y reflejaré la modificación. Por ahora, el despliegue queda sobre una sola VM.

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
   <img width="523" height="153" alt="imagen" src="https://github.com/user-attachments/assets/52e29d34-b510-425a-b3a7-d5c9d493ba8b" />
<img width="1631" height="300" alt="imagen" src="https://github.com/user-attachments/assets/10a48834-74d2-471c-bd2d-8e7d7046629e" />

2. **Drift:** se modifica a mano una regla del NSG desde el portal de Azure.
   <img width="1640" height="298" alt="imagen" src="https://github.com/user-attachments/assets/f09df9df-838e-476a-bc6e-1fe6c47729dd" />

3. **Observación:** `terraform plan` detecta la diferencia entre el código y la realidad.


   ```bash
   # module.network.azurerm_network_security_group.public will be updated in-place
   ```
   ```bash
  
      ~ security_rule       = [
          - { ...
          - { ...}

        Plan: 0 to add, 1 to change, 0 to destroy.
        
        ───────────────────────────────────────────────────────────────
        
        Note: You didn't use the -out option to save this plan, so
        Terraform can't guarantee to take exactly these actions if you
        run "terraform apply" now.
        Releasing state lock. This may take a few moments...
        Código de salida: 2
    
    ```

4. **Reconciliación:** `terraform apply` devuelve el NSG al estado definido en el código.

   ```bash
    Apply complete! Resources: 0 added, 1 changed, 0 destroyed.
    ```
<img width="1621" height="285" alt="imagen" src="https://github.com/user-attachments/assets/2122638f-be52-4e47-aa16-372699c406e7" />

## Destrucción

Para no consumir crédito entre sesiones, la infraestructura se destruye desde `infra/`. El bootstrap no se toca, así que el estado remoto se conserva.

```bash
terraform destroy
```

```bash
Releasing state lock. This may take a few moments...

Destroy complete! Resources: 27 destroyed.
```

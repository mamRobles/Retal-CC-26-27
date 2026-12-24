# Hito 4: Despliegue continuo, reconciliación y seguridad

Cada merge a `main` despliega Retales en Azure sin intervención manual. Antes de desplegar, el pipeline comprueba que la infraestructura coincide con el código de Terraform, y si alguien la ha cambiado a mano, se detiene.

## Puesta en marcha

Con el bootstrap aplicado y los secretos subidos a GitHub, desde la raíz del repositorio:

```bash
terraform -chdir=infra plan -out=infra.tfplan
terraform -chdir=infra apply infra.tfplan
```

Después, cada merge a `main` se despliega solo. Para desplegar el último commit sin hacer otro merge, se relanza la última ejecución del CD.
## Arquitectura

```mermaid
flowchart LR
    U[Internet] -->|80| PIP[IP pública + FQDN]
    subgraph RG[rg-retales-dev · spaincentral]
        subgraph VNET[VNet 10.20.0.0/16]
            subgraph PUB[Subred pública 10.20.1.0/24 · NSG]
                VMR[VM retales]
            end
            subgraph MAT[Subred materiales 10.20.3.0/24 · NSG]
                VMM[VM materiales<br/>sin IP pública]
            end
            subgraph PRIV[Subred privada 10.20.2.0/24]
                DBR[(PostgreSQL<br/>retales)]
                DBM[(PostgreSQL<br/>materiales)]
            end
        end
        KVR[Key Vault retales]
        KVM[Key Vault materiales]
    end
    PIP --> VMR
    VMR -->|8000| VMM
    VMR -->|5432 SSL| DBR
    VMM -->|5432 SSL| DBM
    VMR -->|identidad administrada| KVR
    VMM -->|identidad administrada| KVM
```

### Cambios en este hito

- **Un entorno por microservicio:** en el hito 3, retales y materiales compartían VM, PostgreSQL y Key Vault. Ahora cada uno tiene los suyos y su propia identidad, y solo comparten la red. Ya es database per service incluso en infraestructura :)
- **Materiales aislado:** no tiene IP pública y su NSG solo acepta peticiones de la subred de retales al puerto 8000.
- **Identidad para GitHub Actions:** se crea en `infra/bootstrap/`, así que sobrevive a los `destroy`.
- **Workflow de CD:** `.github/workflows/cd.yml`.

### Pero Mar... ¿no ibas a usar Azure Container Apps?

Sí, pero no hemos dado Kubernetes, así que no. Dos vm, dos bases de datos, dos keyvaults.

## Workflow de despliegue continuo

```mermaid
flowchart LR
    M[Merge a main] --> CI[CI: tests y<br/>publicar en GHCR]
    CI -->|éxito| D{terraform plan<br/>-detailed-exitcode}
    D -->|0: sin cambios| A[Desplegar<br/>materiales] --> R[Desplegar<br/>retales]
    D -->|2: drift · 1: error| S[Se detiene]
```

Cuando el CI termina con éxito en main, el CD despliega en cada VM, mediante az vm run-command (sin SSH ni IP pública para materiales), las imágenes de GHCR etiquetadas con sha-<commit>, reemplazando los contenedores de forma inmutable y dando el despliegue por bueno solo si /health/ responde.
Resultado del CD con la infraestructura encendida:

<img width="494" height="379" alt="CD completado con éxito tras lanzar la infraestructura" src="https://github.com/user-attachments/assets/4487548d-0977-451a-9f33-bcc97b395a5c" />

<img width="957" height="460" alt="Aplicación funcionando en Azure" src="https://github.com/user-attachments/assets/cc201b67-7ab5-4d6e-99f5-9b3cdcf8feee" />

La imagen en ejecución lleva la etiqueta de su commit:

```bash
az vm run-command invoke -g rg-retales-dev -n vm-retales-dev --command-id RunShellScript \
  --scripts "docker ps --format '{{.Image}} {{.Status}}'" --query 'value[0].message' -o tsv
```

<img width="518" height="173" alt="Imagen desplegada con la etiqueta de su commit" src="https://github.com/user-attachments/assets/b8f02e8d-2b39-426c-b7eb-4813b387dea1" />

## Auditoría del Reconciler

El job `drift` va antes del despliegue y ejecuta `terraform plan -detailed-exitcode`. Si detecta diferencias, detiene el pipeline. No reconcilia por su cuenta, así GitHub no necesita permisos para modificar la infraestructura.

1. No existe ninguno de los recursos del código, así que el CD se niega a desplegar.

   <img width="935" height="869" alt="El CD se detiene cuando la infraestructura no está lanzada" src="https://github.com/user-attachments/assets/132304a7-df7e-4ca1-b63f-5aaa8b2fe3cb" />

2. Se cambia a mano una regla del NSG.

   ```bash
   az network nsg rule update -g rg-retales-dev --nsg-name nsg-retales-dev-public \
     -n Allow-HTTPS-Internet --access Deny --query access -o tsv
   ```

   <img width="520" height="71" alt="La regla pasa a Deny" src="https://github.com/user-attachments/assets/a26125e1-ea1f-4a80-b2d2-382daf957f24" />

3. El CD encuentra la diferencia y no llega a desplegar.

   <img width="937" height="901" alt="El CD detecta el drift" src="https://github.com/user-attachments/assets/e904c58f-1884-44dc-8d84-08cb2bf88d8d" />

   <img width="528" height="296" alt="Detección del drift y fallo del CD en la terminal" src="https://github.com/user-attachments/assets/ac53d1f8-9215-4397-b135-77c5852a33f3" />

4. `terraform apply` devuelve la regla al estado definido en el código.

   ```bash
   terraform -chdir=infra plan -out=infra.tfplan
   # Plan: 0 to add, 1 to change, 0 to destroy.
   terraform -chdir=infra apply infra.tfplan
   # Apply complete! Resources: 0 added, 1 changed, 0 destroyed.
   ```

   Al relanzar el CD, la auditoría pasa y se despliega:

   <img width="522" height="381" alt="El CD vuelve a completarse con éxito" src="https://github.com/user-attachments/assets/859274e7-db74-4b79-8a5d-e0ad02984acc" />

## Seguridad

### Modelo de responsabilidad compartida

| Capa | Responsable | Controles aplicados |
|---|---|---|
| Centros de datos, hardware y virtualización | Azure | — |
| Motor de PostgreSQL y servicio Key Vault | Azure | Sin acceso público a las bases de datos, SSL obligatorio y permisos por roles |
| Red | Yo | NSG que deniega todo lo no permitido; SSH solo desde mi IP |
| Máquinas virtuales y contenedores | Yo | Acceso solo con clave SSH; contenedores sin root |
| Identidades, secretos y datos | Yo | Mínimo privilegio, Key Vault y GitHub Secrets |

### Secretos

- Todas las credenciales que necesita el pipeline están en GitHub Secrets: contraseñas, claves de Django, token entre servicios, configuración del estado remoto e identificadores de Azure.

### Mínimo privilegio

La identidad de GitHub Actions tiene cuatro roles. No puede crear, modificar ni borrar infraestructura:

| Rol | Ámbito | Para qué |
|---|---|---|
| Reader | Suscripción | Leer los recursos en `terraform plan` |
| Storage Blob Data Reader | Contenedor `tfstate` | Leer el estado remoto |
| Key Vault Secrets User | `rg-retales-dev` | Comprobar los secretos en `terraform plan` |
| Retales Deploy | `rg-retales-dev` | Ejecutar el despliegue en las VMs |

`Retales Deploy` es un rol a medida con un único permiso: `Microsoft.Compute/virtualMachines/runCommand/action`.

## RGPD

La infraestructura y los datos están en `spaincentral`, dentro de la Unión Europea:

```bash
az resource list -g rg-retales-dev --query "[].{nombre:name, region:location}" -o table
```

| Nombre | Región |
|---|---|
| vm-retales-dev | spaincentral |
| vm-materiales-dev | spaincentral |
| vm-retales-dev_OsDisk_1_235471c776b04798836fb179ec2697ec | spaincentral |
| vm-materiales-dev_OsDisk_1_16c28ee63bd14b47942df8643298e430 | spaincentral |
| psql-retales-dev-cf9965 | spaincentral |
| psql-materiales-dev-cf9965 | spaincentral |
| kv-retales-dev-cf9965 | spaincentral |
| kv-materiales-dev-cf9965 | spaincentral |
| id-retales-dev-vm | spaincentral |
| id-materiales-dev-vm | spaincentral |
| nic-retales-dev-vm | spaincentral |
| nic-materiales-dev-vm | spaincentral |
| pip-retales-dev | spaincentral |
| vnet-retales-dev | spaincentral |
| nsg-retales-dev-public | spaincentral |
| nsg-retales-dev-materiales | spaincentral |
| rt-retales-dev-public | spaincentral |
| retales.private.postgres.database.azure.com | global |
| retales.private.postgres.database.azure.com/link-retales-dev-postgres | global |

La zona DNS privada y su enlace aparecen como `global` porque Azure no los ofrece por región. Solo contienen nombres internos de los servidores, no datos personales.


Para no consumir crédito, la infraestructura se destruye entre sesiones. Mientras está apagada, el CD se detiene en la auditoría:

```bash
terraform -chdir=infra destroy
```

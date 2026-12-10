# Examen final: React + GitHub Actions + Docker + OCI

Entrega independiente del portafolio anterior. Incluye una página React, **1 test automatizado**, Dockerfile, Docker Compose y un pipeline que trabaja con las ramas `dev` y `main`.

**Estado de esta entrega:** por solicitud del propietario se prepara el código sin desplegar todavía. `DEPLOY_ENABLED` está desactivado por defecto: ambas ramas validan el proyecto, y los jobs de publicación y OCI quedan omitidos. No existe aún una IP pública nueva de este examen.

## Qué hace la automatización

| Evento | Resultado |
| --- | --- |
| Push a `dev` | Instala dependencias, ejecuta 1 test, compila React y valida Terraform, Ansible y Compose. |
| Push a `main` con `DEPLOY_ENABLED=true` | Repite la validación, construye y verifica la imagen, la publica en Docker Hub y despliega en OCI. |
| Despliegue completado | Muestra IP pública, URL, commit, imagen y resultado en el resumen de Actions; guarda `resultado-examen-final` como artifact. |

Pipeline: `.github/workflows/pipeline.yml`.

La VM, VCN, subred, bucket de estado, imagen Docker y carpeta `/opt/examen-final` pertenecen exclusivamente a esta entrega. El estado remoto se guarda en el bucket privado y versionado `examen-final-tfstate`, objeto `examen-final/production.tfstate`.

## Ejecutar en desarrollo

Requiere Node.js 22.13 o posterior; el pipeline utiliza Node.js 24.

```bash
npm ci
npm test
npm run dev
```

Abrir `http://127.0.0.1:5173`. Para compilar: `npm run build`.

El test de `src/App.test.jsx` renderiza el componente React y comprueba que presenta el flujo CI/CD y enlaza correctamente la evidencia de GitHub.

## Docker local

```bash
docker compose up -d --build --wait
```

Abrir `http://localhost:8080`. Comprobar `http://localhost:8080/healthz`. La imagen contiene Nginx sin privilegios y sirve el build de React. En OCI el host publica el puerto 80.

La imagen de producción se publica como `DOCKERHUB_USERNAME/examen-final`, con las etiquetas `latest` y el SHA del commit. La VM utiliza su digest inmutable. `/deployment.json` permite comprobar que el SHA publicado coincide con el commit que disparó el pipeline.

## Configuración de GitHub

Crear un repositorio independiente llamado `examen-final`, con ramas `dev` y `main`.

En **Settings → Secrets and variables → Actions**:

| Nombre | Tipo | Contenido |
| --- | --- | --- |
| `DOCKERHUB_USERNAME` | Variable | Usuario de Docker Hub. |
| `DOCKERHUB_TOKEN` | Secreto del repositorio | Token de lectura/escritura para publicar la imagen. |
| `OCI_REGION` | Variable | `sa-saopaulo-1`. |
| `TF_STATE_BUCKET` | Variable | `examen-final-tfstate`. |
| `ADMIN_SSH_CIDR` | Variable opcional | IP del administrador con `/32`. |
| `DEPLOY_ENABLED` | Variable | Mantener `false` o sin definir hasta autorizar el despliegue; usar `true` para activar publicación y OCI. |

En **Settings → Environments → production**, guardar estos secretos:

| Secreto | Contenido |
| --- | --- |
| `OCI_TENANCY_OCID` | OCID de tenancy. |
| `OCI_USER_OCID` | OCID del usuario autorizado. |
| `OCI_FINGERPRINT` | Huella de la clave API registrada. |
| `OCI_PRIVATE_KEY` | PEM privado completo de la clave API de OCI. |
| `OCI_COMPARTMENT_OCID` | Compartimento exclusivo o compartimento autorizado para la entrega. |
| `SSH_PRIVATE_KEY` | Clave privada SSH sin contraseña, exclusiva del examen. |

Al autorizar el despliegue, limitar el environment `production` a la rama `main`, configurar los secretos y establecer `DEPLOY_ENABLED=true`. Después ejecutar el workflow manualmente desde `main` o realizar un nuevo push. Las credenciales no se escriben en los archivos `.tf`: `scripts/prepare-ci.py` prepara la configuración temporal y las variables de Terraform. Los `.example` son plantillas para uso manual.

El repositorio de Docker Hub debe ser **público** para que la VM pueda descargar la imagen sin recibir el token de escritura.

## OCI y configuración de la VM

Terraform crea una VCN `10.60.0.0/16`, subred pública `10.60.1.0/24`, Internet Gateway, rutas, reglas de red y una VM nueva **Ubuntu 24.04**, forma `VM.Standard.E2.1.Micro`, disco de 50 GB e IP pública. SSH se limita a los CIDR autorizados. HTTP se publica por el puerto 80.

La forma Micro puede ser Always Free según la cuenta, las cuotas y la disponibilidad. Revisar el almacenamiento existente: los 50 GB adicionales pueden generar cargos si se supera la cuota gratuita. No se selecciona automáticamente una forma de pago si no hay capacidad Micro.

Ansible instala Git, Docker, Compose, UFW e iptables; persiste reglas del firewall; descarga la imagen y arranca el servicio desde `/opt/examen-final`. También verifica que responde la aplicación esperada.

El pipeline registra la clave de host SSH en la primera conexión (TOFU). Para entornos que requieran mayor seguridad, verificar la huella por un canal independiente antes del primer acceso.

## Evidencia para presentar

1. En **Actions**, abrir una ejecución de `dev`: debe mostrar el test aprobado y compilación correcta; publicación y despliegue quedan omitidos.
2. Mientras el despliegue esté desactivado, `main` muestra la validación en verde y dos jobs omitidos. Después de activarlo y desplegar, los tres jobs deben quedar en verde.
3. En el resumen final, mostrar la **IP pública**, la URL, el commit verificado y la imagen desplegada.
4. Abrir la URL pública y la página de la imagen en Docker Hub.
5. Descargar el artifact `resultado-examen-final`, que contiene `resultado.json` con los datos de esa ejecución.

La página muestra el SHA y la rama usados al construirla; esto ayuda a relacionar visualmente el sitio con el resultado de la automatización.

## Comandos para publicar las ramas

```bash
git push -u origin dev
git switch -c main
git push -u origin main
```

En las siguientes entregas: trabajar en `dev`, verificar el test, integrar a `main` y hacer push. GitHub Actions se encarga del despliegue. Los despliegues se serializan para no interrumpir un `terraform apply`.

## Referencias

- [React: renderToStaticMarkup](https://react.dev/reference/react-dom/server/renderToStaticMarkup)
- [Secretos de GitHub Actions](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets)
- [Backend OCI de Terraform](https://developer.hashicorp.com/terraform/language/backend/oci)

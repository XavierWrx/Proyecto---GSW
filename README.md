# Proyecto GSW - Fase 2

## Portal de Tutorías Gratuitas

Nuestro proyecto es un portal de tutorías gratis para estudiantes de bachillerato en Matemáticas, Ciencias e Inglés.

**Integrantes:** Wendy Yessenia Flores Reyes, Anderson Saul Maravilla Callejas, Rodrigo Xavier Mejía Bermudez, Emerson Raúl Ventura Castillo y Javier Alexander Barahona Mejía.

**¿A quién ayuda y qué problema resuelve?** Ayuda a estudiantes de bachillerato con pocos recursos y a universitarios que quieren dar tutorías como voluntariado. Resuelve que quien necesita refuerzo no sabe con quién acudir y los tutores no tienen un medio ordenado para ofrecer su ayuda.

En esta fase tenemos la base funcionando: Apache sirve la página por HTTPS y las peticiones a /api se mandan con ProxyPass al backend hecho en Express con TypeScript.

## Arquitectura

```
Navegador (https://tutorias.local)
        |
        v
Apache - puerto 443 (HTTPS con certificado de mkcert)
        |
        |---- /        -> archivos de la carpeta public/ (index.html)
        |
        |---- /api/... -> ProxyPass -> Express en localhost:9090
                                              |
                                              v
                                      lista de tutores (en servidor.ts)
```

Cómo funciona:

1. El navegador entra a https://tutorias.local y Apache responde por el puerto 443 usando el certificado que hicimos con mkcert.
2. Si se pide la página principal, Apache la toma directo de la carpeta public/.
3. Si la ruta empieza con /api, Apache no la contesta, sino que la pasa a Express en el puerto 9090 con ProxyPass.
4. Express busca los tutores (y los filtra por materia si se manda el parámetro) y devuelve un JSON.
5. Apache le regresa esa respuesta al navegador.

El mismo flujo en diagrama (se ve renderizado en GitHub):

```mermaid
flowchart LR
    N[Navegador] -- HTTPS 443 --> A[Apache<br/>tutorias.local]
    A -- "/ (estático)" --> P[public/<br/>index.html + styles.css]
    A -- "ProxyPass /api" --> E[Express + TypeScript<br/>localhost:9090]
    E --> D[(Datos de tutores)]
    A -. "puerto 80: redirige" .-> N
```

## Archivos del proyecto

- `src/servidor.ts`: el backend con Express y las rutas de la API
- `public/index.html` y `public/styles.css`: la página y sus estilos, que sirve Apache
- `docs/capturas/`: capturas de evidencia (candado HTTPS y API funcionando)
- `config/tutorias.local.conf`: virtual host para el puerto 80 (redirige a HTTPS)
- `config/tutorias.local-ssl.conf`: virtual host para el puerto 443 con SSL
- `.gitignore`: para no subir node_modules, dist ni la llave privada del certificado

## La API

| Ruta | Descripción |
|---|---|
| `GET /api/salud` | Estado del servicio |
| `GET /api/materias` | Materias disponibles |
| `GET /api/tutores` | Todos los tutores |
| `GET /api/tutores?materia=...` | Tutores de una materia |
| `GET /api/tutores/:id` | Ruta dinámica: un tutor por su id (devuelve 404 en JSON si no existe) |

`GET /api/tutores` devuelve todos los tutores.

`GET /api/tutores?materia=ingles` devuelve solo los de esa materia (no importa si se escribe con mayúsculas o incompleto, por ejemplo `?materia=mate`).

Ejemplo de respuesta:

```json
{
  "total": 1,
  "tutores": [
    { "id": 1, "tutor": "Wendy Flores", "materia": "Matemáticas", "horario": "Lun/Mié 16:00", "cupos": 4 }
  ]
}
```

## Cómo levantarlo

Nosotros usamos Windows con WSL (Ubuntu), Apache y Node.js 18 o más.

### 1. Instalar lo necesario

```bash
sudo apt update
sudo apt install -y git apache2 nodejs npm
```

### 2. Clonar el repo

```bash
sudo chown -R $USER:$USER /var/www
cd /var/www
git clone https://github.com/XavierWrx/Proyecto---GSW.git
cd Proyecto---GSW
```

### 3. Correr el backend

```bash
npm install
npm run build
npm start
```

Tiene que salir `Servidor Express corriendo en http://localhost:9090`. Esa terminal se deja abierta.

Para probar que sí responde (en otra terminal):

```bash
curl http://localhost:9090/api/tutores
```

### 4. Crear el certificado

El certificado lo creamos desde PowerShell en Windows para que el navegador confíe en él:

```powershell
winget install FiloSottile.mkcert
mkcert -install
cd $HOME
mkcert tutorias.local
```

Eso crea `tutorias.local.pem` y `tutorias.local-key.pem`. Después se copian a WSL (cambiar TU_USUARIO por el usuario de Windows):

```bash
sudo mkdir -p /etc/apache2/ssl/tutorias.local
sudo cp /mnt/c/Users/TU_USUARIO/tutorias.local*.pem /etc/apache2/ssl/tutorias.local/
```

La llave (`tutorias.local-key.pem`) no se sube al repo, por eso está en el .gitignore.

### 5. Configurar Apache

En los archivos de config/ el DocumentRoot dice `[DIRECCION DE PROYECTO]`, hay que cambiarlo por la ruta de la carpeta public. Se puede hacer con este comando:

```bash
sed -i 's#\[DIRECCION DE PROYECTO\]#/var/www/Proyecto---GSW/public#g' config/*.conf
```

Apache necesita permiso de lectura sobre los archivos de `public/`:

```bash
chmod 644 public/index.html public/*.css
```

Luego copiamos los archivos y activamos los módulos y los sitios:

```bash
sudo cp config/tutorias.local.conf config/tutorias.local-ssl.conf /etc/apache2/sites-available/
sudo a2enmod ssl proxy proxy_http
sudo a2ensite tutorias.local.conf tutorias.local-ssl.conf
sudo apache2ctl configtest
sudo service apache2 restart
```

El configtest tiene que decir `Syntax OK`.

### 6. Agregar el dominio

En Windows hay que abrir el bloc de notas como administrador y editar `C:\Windows\System32\drivers\etc\hosts`. Al final se agrega:

```
127.0.0.1   tutorias.local
```

### 7. Probar

- https://tutorias.local : tiene que cargar la página con el candado
- https://tutorias.local/api/tutores : tiene que mostrar el JSON de los tutores
- https://tutorias.local/api/tutores?materia=ciencias : solo el tutor de ciencias
- https://tutorias.local/api/tutores/2 : un solo tutor por su id (ruta dinámica)
- http://tutorias.local : tiene que redirigir a https

Para comprobar desde la terminal que Apache entrega el HTML y el CSS:

```bash
curl -s https://tutorias.local/ | head -n 15
curl -s https://tutorias.local/styles.css | head -n 5
```

## Evidencias

Las capturas del sitio con el candado y de la API funcionando por el proxy van en la carpeta [`docs/capturas/`](docs/capturas/) (pendiente). Capturas que pide la actividad: el sitio con el candado sin advertencias, la API respondiendo a través de Apache, y la terminal con Express corriendo.

## Lo que falta para las siguientes fases

El clúster con Docker (fase 3) y el balanceador con Nginx (fase 4).



## Fase 3 — Clúster con Docker Compose y Nginx

En esta fase levantamos dos instancias de la API del Portal de Tutorías Gratuitas para distribuir las solicitudes y comprobar que el servicio sigue respondiendo al detener uno de los nodos.

### Arquitectura del clúster

```mermaid
flowchart TD
    A["Navegador o terminal"] -->|"HTTPS por el puerto 443"| B["Nginx"]
    B -->|"Página y estilos"| C["Archivos de public/"]
    B -->|"Peticiones a la API"| D["Express en nodo1"]
    B -->|"Peticiones a la API"| E["Express en nodo2"]
```

El archivo [`docker-compose.yml`](docker-compose.yml) define dos nodos, `nodo1` y `nodo2`. Ambos ejecutan la misma imagen `portal-tutorias:1.0`, que se construye a partir del [`Dockerfile`](Dockerfile), y usan las mismas variables de entorno, `NODE_ENV=production` y `PORT=9090`.

Nginx es el único punto de entrada desde el equipo anfitrión. Sirve la página del portal, redirige HTTP a HTTPS y reparte las peticiones de `/api/` entre los nodos mediante *round-robin*. Los dos nodos de Express escuchan en el puerto `9090` dentro de la red de Docker.

### Health check y detección de fallos

Docker Compose consulta `GET /api/salud` en cada nodo cada cinco segundos. Durante el arranque, Compose espera a que los dos nodos estén en estado `healthy` antes de iniciar Nginx.

Una vez iniciado el clúster, Nginx detecta errores al comunicarse con los nodos. Si una conexión falla o se agota el tiempo de espera, puede reintentar la petición en el otro nodo. El campo `nodo` de la respuesta de `/api/salud` indica qué instancia atendió la solicitud. La configuración se encuentra en [`nginx/nginx.conf`](nginx/nginx.conf).

### Cómo levantar el clúster

1. Tener Docker Compose y `mkcert` instalados. Desde la raíz del repositorio, generar el certificado para `tutorias.local`. Ejecutar `mkcert -install` en el sistema donde se abrirá el navegador para que confíe en el certificado local.

   ```sh
   mkcert -install
   mkcert -cert-file certs/tutorias.local.pem -key-file certs/tutorias.local-key.pem tutorias.local
   ```

2. Agregar `127.0.0.1 tutorias.local` al archivo `hosts` del equipo donde se hará la prueba. Si se usa Windows para el navegador y WSL para la terminal, comprobar también que el dominio resuelva dentro de WSL.

3. Si Apache sigue usando los puertos `80` o `443` de la fase anterior, detenerlo antes de iniciar Nginx. Luego ejecutar:

   ```sh
   docker compose up -d --build
   docker compose ps
   ```

4. Confirmar que `nodo1` y `nodo2` aparezcan como `healthy`. Abrir `http://tutorias.local` y comprobar que redirija a `https://tutorias.local`.

### Demostración del balanceo y failover

**1. Comprobar el balanceo.** Desde una terminal Bash, ejecutar el script de demostración. Cada línea muestra el código HTTP y el nodo que atendió la petición. Con ambos nodos activos, deben aparecer respuestas de `nodo1` y `nodo2`.

```bash
bash scripts/demo-failover.sh
```

El script usa `curl -k` para las peticiones de prueba. La confianza del certificado se verifica por separado al abrir el portal en el navegador.

**2. Detener un nodo.** Mantener el script en ejecución y, desde otra terminal, detener `nodo1`.

```sh
docker compose stop nodo1
```

En la evidencia guardada, las diez consultas realizadas después de detener `nodo1` fueron atendidas por `nodo2`. Los logs también registran un tiempo de espera agotado al conectar con un nodo y respuestas `HTTP 200` durante la prueba.

**3. Revisar los logs y recuperar el nodo.**

```sh
docker compose logs --since 5m nginx
docker compose start nodo1
docker compose ps
```

Cuando `nodo1` vuelva a estar disponible, comprobar que el script muestre respuestas de ambos nodos. Para terminar la prueba, presionar `Ctrl+C`.

### Evidencias de la fase 3

| Evidencia | Resultado registrado |
| --- | --- |
| [Clúster y health check](3-fase-Evidencia/01_Cluster_y_Health_Check.png) | Las dos instancias aparecen como `healthy`. |
| [Balanceo con Nginx](3-fase-Evidencia/02_Balanceo_Nginx_HTTPS.png) | Diez peticiones a `/api/salud` alternan entre `nodo1` y `nodo2`. |
| [Failover con el primer nodo detenido](3-fase-Evidencia/03_Failover_Nodo1_Detenido.png) | `nodo2` atiende las diez consultas realizadas después de detener el primer nodo. |
| [Logs de Nginx](3-fase-Evidencia/04_Logs_Deteccion_Fallo.png) | Se registra un error de conexión por tiempo de espera y respuestas `HTTP 200`. |
| [Portal en el navegador](3-fase-Evidencia/05_Portal_HTTPS.png) | El portal carga en `tutorias.local`. |
| [API de materias y tutores](3-fase-Evidencia/06_API_tutoresMaterias.png) | Las rutas `/api/materias` y `/api/tutores` devuelven datos en JSON. |

En las capturas de la demo aparecen nombres de contenedor con el prefijo `tutorias-` y un puerto publicado `8080`. Para reproducir la prueba con el Compose del repositorio, se usan los servicios `nodo1`, `nodo2` y `nginx`, con los puertos `80` y `443` publicados por Nginx.
# Despliegue de Dolce Gelato (GitHub + Clever Cloud + Render)

Sigue el mismo camino del laboratorio de la semana 15 (pasos 7 a 11): Angular se compila y se sirve
desde Spring Boot, Render construye la imagen con el `Dockerfile` y la base de datos es un MySQL
remoto en Clever Cloud.

```
Navegador ──HTTPS──> Render (Tomcat: Angular + API REST /api) ──JDBC con TLS──> MySQL Clever Cloud
```

## Qué cambió respecto al proyecto original

| Archivo | Cambio | Por qué |
|---|---|---|
| `Dockerfile`, `.dockerignore`, `.gitignore` (raíz) | Nuevos, como en el laboratorio | Render construye Angular y el JAR desde el código |
| `backend/.../application.properties` | `PORT`, `DB_URL`, `DB_USER`, `DB_PASSWORD`, `JWT_SECRETO` salen de variables de entorno; pool de 2 conexiones | Las claves no van a GitHub y Render asigna el puerto |
| `backend/.../SecurityConfig.java` | Lo que no es `/api/**` es público; `/error` es público | Antes, `index.html` y los `.js` de Angular exigían rol ADMIN |
| `backend/.../AngularController.java` | Nuevo: devuelve `index.html` en las rutas de Angular | Sin esto, recargar `/atencion` o abrir `/seguimiento/CODIGO` da 404 |
| `frontend/src/app/shared/config.ts` | `API_URL = '/api'` | Angular y la API están en el mismo servidor: no hace falta CORS |
| `frontend/proxy.conf.json` y `angular.json` | Proxy de `ng serve` hacia `localhost:8080` | Para seguir trabajando con `ng serve` en el puerto 4200 |

En la PC todo sigue funcionando igual: si no hay variables de entorno, el backend usa el MySQL local
(`root` / `12345`).

## 1. Subir a GitHub

Crear un repositorio nuevo (por ejemplo `dolce-gelato-web`) y subir esta carpeta tal cual: `backend/`,
`frontend/` y los archivos de la raíz. Antes del commit:

```bash
git status --short
git ls-files -ci --exclude-standard   # no debe listar nada
```

No deben subirse `node_modules`, `target`, `dist` ni `backend/src/main/resources/static`.

## 2. Probar el JAR en la PC o en Codespaces (paso 7 del laboratorio)

```bash
cd frontend
npm ci && npx ng build --configuration production
cd ..
mkdir -p backend/src/main/resources/static
cp -a frontend/dist/frontend/browser/. backend/src/main/resources/static/
cd backend
./mvnw clean package
java -jar target/backend-0.0.1-SNAPSHOT.jar
```

Comprobar en `http://localhost:8080`:

- `/` muestra la carta.
- `/login` → `admin` → entra a `/admin`. **Recargar con F5 en `/admin/productos` y en `/atencion`: no debe salir 404.**
- `/swagger-ui.html` abre la documentación.
- `/api/productos/carta` devuelve JSON.

## 3. MySQL en Clever Cloud (paso 9)

1. Crear el add-on MySQL DEV y anotar `MYSQL_ADDON_HOST`, `PORT`, `DB`, `USER` y `PASSWORD`.
2. **No hace falta importar SQL**: al primer arranque Hibernate crea las 12 tablas y
   `InicializadorCarta` / `InicializadorUsuarios` cargan la carta y las cuentas de prueba.
3. Prueba opcional desde Codespaces, con la variable `DB_URL` armada como en el paso 4 (más abajo) y el
   JAR del paso 2:

```bash
read -rsp 'Clave remota: ' DB_PASSWORD; echo
export DB_USER=USUARIO_DEL_ADDON DB_PASSWORD
export DB_URL="jdbc:mysql://HOST:PUERTO/BASE?sslMode=REQUIRED&serverTimezone=America/Lima"
java -jar target/backend-0.0.1-SNAPSHOT.jar
```

En el log debe aparecer `Carta 2026 cargada: 17 categorías, 82 productos...`.

## 4. Render (paso 10)

New → Web Service → el repositorio → Language **Docker**, Dockerfile Path `./Dockerfile`,
Root Directory vacío, Instance Type Free.

Environment Variables (sin comillas):

| KEY | VALUE |
|---|---|
| `DB_URL` | `jdbc:mysql://HOST:PUERTO/BASE?sslMode=REQUIRED&serverTimezone=America/Lima` |
| `DB_USER` | usuario del add-on |
| `DB_PASSWORD` | clave vigente del add-on |
| `JWT_SECRETO` | una clave nueva de 32 caracteres o más (por ejemplo, la salida de `openssl rand -base64 48`) |

No definir `PORT` (lo asigna Render). Health Check Path: `/`.

`sslMode=REQUIRED` es la misma excepción del laboratorio para Clever Cloud DEV: cifra, pero no
verifica la identidad del servidor.

## 5. Apenas esté Live: cambiar las claves de prueba

Ingresar con `admin / admin123` → Admin → Usuarios y **cambiar la contraseña** de las 6 cuentas de
prueba (`admin`, `atencion.manana`, `atencion.tarde`, `cocina`, `reparto` y el cliente `912345678`).

No borrarlas ni cambiarles el usuario: `InicializadorUsuarios` vuelve a crear con la clave por defecto
cualquier cuenta de prueba que falte cada vez que el servicio arranca.

## 6. Comprobar (pasos 10.2 y 11)

```bash
read -rp 'URL de Render: ' URL
curl -fsS "$URL/api/productos/carta" | head -c 300; echo
curl -fsS "$URL/api/zonas"
curl -I "$URL"
curl -I "$URL/atencion"          # 200, no 404
```

Despliegue manual con Deploy Hook y automático con Auto-Deploy: igual que en 10.3 y 10.4 del
laboratorio, cambiando por ejemplo un texto de la portada en `frontend/src/app/pages/inicio/inicio.html`.

## Notas

- El plan Free de Render suspende el servicio cuando no tiene visitas; la primera visita después tarda en
  responder mientras Spring Boot arranca. No usar pings artificiales.
- Las pantallas del personal consultan cada 15 segundos solo mientras están abiertas.
- `ddl-auto=update` está bien para el curso; en un despliegue real se usaría Flyway o Liquibase.

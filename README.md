# Práctica 0614: despliegue seguro en capas (app.daw.local)
 
Nginx como proxy inverso HTTPS delante de una aplicación Node.js/Express aislada, orquestado con Docker Compose.
 
## 1. Arquitectura y flujo de red
 
```
Cliente (host)
   |  HTTP :80  -> 301 -> HTTPS
   |  HTTPS :443 (TLS 1.2 / 1.3)
   v
[ proxy: Nginx 1.27 ]   frontend_net + backend_net
   |  HTTP interno + cabeceras X-Forwarded-*
   v   backend_net (internal: true)
[ app: Node.js 20 / Express :3000 ]   sin puertos publicados, usuario node
```
 
| Decisión | Motivo |
|---|---|
| `internal: true` en `backend_net` | La red no tiene salida al exterior y la app solo es accesible desde el proxy |
| `depends_on: service_healthy` | Nginx arranca cuando el healthcheck de la app responde |
| Montajes `:ro` | El proxy no puede modificar su configuración ni los certificados |
| `USER node` | Limita el daño si la aplicación se ve comprometida |
| `trust proxy 1` | Express toma IP y protocolo de las cabeceras de un único proxy |
 
## 2. Despliegue
 
Requisitos: Docker con Compose v2, OpenSSL, curl y Git (en Windows, usar Git Bash).
 
```bash
./generar-certificado.sh        # crea .crt y .key en nginx/certs/
docker compose up -d --build
docker compose ps
```
 
Para abrirlo en el navegador, añadir `127.0.0.1 app.daw.local` al fichero hosts. El aviso de certificado es normal por ser autofirmado.
 
Parada: `docker compose down`
 
## 3. Pruebas de verificación
 
`./verificar.sh` ejecuta las seis pruebas y guarda las salidas en `evidencias.md`.
 
| ID | Prueba | Resultado esperado | Qué demuestra |
|----|--------|--------------------|---------------|
| 1 | `docker compose ps` | app `Up (healthy)`; proxy con 80 y 443 | El healthcheck funciona y solo el proxy publica puertos |
| 2 | `curl -I` por HTTP | `301` y `Location: https://...` | No se sirve la aplicación en claro |
| 3 | `curl -kIv` por HTTPS | TLS 1.2/1.3, `HTTP/2 200`, HSTS, nosniff, DENY, `server: nginx` | Canal cifrado, cabeceras activas y versión oculta |
| 4 | `/api/info` | `protocolo_recibido` y `x-forwarded-proto` = `https` | Express interpreta las cabeceras del proxy |
| 5 | `curl` al 3000 y `whoami` | Conexión rechazada y `node` | Backend aislado y sin privilegios |
| 6 | `tail` del log | Una línea JSON por petición | Registros listos para ingesta |
 
En la prueba 6, la petición redirigida (301) tiene los campos `upstream_*` vacíos porque Nginx responde sin contactar con el backend.
 
### Evidencias obtenidas
 
<!-- Pegar aquí el contenido de evidencias.md y comentar cada resultado -->
 
## 4. Registros
 
- `access_log`: `logs/nginx/app_access.json.log`, en JSON con `escape=json`, incluye latencia (`request_time`, `upstream_response_time`) y estado del backend.
- `error_log`: `/var/log/nginx/error.log` (nivel `warn`), en texto, para diagnosticar fallos del proxy.
 
## 5. Recomendaciones para producción real
 
1. **Certificados:** sustituir el autofirmado por Let's Encrypt con certbot (requiere un dominio público; `.local` no sirve) y automatizar la renovación y la recarga de Nginx.
2. **Secretos:** entregar la clave privada mediante Docker Secrets (Swarm, o `secrets` de Compose) o HashiCorp Vault, con permisos mínimos y rotación.
3. **Observabilidad:** recoger el log JSON con Grafana Alloy hacia Loki, o con Filebeat hacia Elasticsearch/Kibana; alertar sobre errores 5xx y latencia.
4. **Rotación de logs:** configurar `logrotate` para evitar llenar el disco.
5. **Endurecimiento:** fijar las imágenes por digest, usar `package-lock.json` con `npm ci`, añadir `Content-Security-Policy` y `Referrer-Policy`, limitar peticiones (`limit_req`), definir límites de CPU y memoria y desactivar `x-powered-by` en Express.
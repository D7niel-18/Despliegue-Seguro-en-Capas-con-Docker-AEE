# Práctica: despliegue seguro en capas.
 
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
 
#### Prueba 1: estado y salud

```text
$ docker compose up -d --build
[... registro de construcción de la imagen omitido ...]
 Image despliegue-seguro-en-capas-con-docker-aee-app Built 
 Container daw0614_proxy Running 
 Container daw0614_app Recreate 
 Container daw0614_app Recreated 
 Container daw0614_app Starting 
 Container daw0614_app Started 
 Container daw0614_app Waiting 
 Container daw0614_app Healthy 

$ docker compose ps
NAME            IMAGE                                           COMMAND                  SERVICE   CREATED          STATUS                   PORTS
daw0614_app     despliegue-seguro-en-capas-con-docker-aee-app   "docker-entrypoint.s…"   app       9 seconds ago    Up 5 seconds (healthy)   3000/tcp
daw0614_proxy   nginx:1.27-alpine                               "/docker-entrypoint.…"   proxy     12 seconds ago   Up 11 seconds            0.0.0.0:80->80/tcp, 0.0.0.0:443->443/tcp
```

**Interpretación:** `daw0614_app` está `Up (healthy)`: el HEALTHCHECK recibe respuesta de `/api/health`. Solo el proxy publica puertos (80 y 443). El `3000/tcp` de la app, sin `->`, es un puerto expuesto en la imagen pero no publicado en el host.

#### Prueba 2: redirección HTTP a HTTPS

```text
$ curl -sS -I --resolve app.daw.local:80:127.0.0.1 http://app.daw.local/api/health
HTTP/1.1 301 Moved Permanently
Server: nginx
Date: Fri, 11 Dec 2026 07:56:05 GMT
Content-Type: text/html
Content-Length: 162
Connection: keep-alive
Location: https://app.daw.local/api/health
```

**Interpretación:** Nginx responde `301 Moved Permanently` y redirige a la misma ruta por HTTPS, así que la aplicación no se sirve en claro. `Server: nginx` no revela la versión.

#### Prueba 3: TLS y cabeceras

```text
$ curl -sS -kIv --resolve app.daw.local:443:127.0.0.1 https://app.daw.local/api/health
* Added app.daw.local:443:127.0.0.1 to DNS cache
* Hostname app.daw.local was found in DNS cache
* Host app.daw.local:443 was resolved.
* IPv6: (none)
* IPv4: 127.0.0.1
*   Trying 127.0.0.1:443...
* schannel: disabled automatic use of client certificate
* ALPN: curl offers http/1.1
* ALPN: server accepted http/1.1
* Established connection to app.daw.local (127.0.0.1 port 443) from 127.0.0.1 port 56336 
* using HTTP/1.x
> HEAD /api/health HTTP/1.1

> Host: app.daw.local

> User-Agent: curl/8.21.0

> Accept: */*

> 

* Request completely sent off
* schannel: remote party requests renegotiation
* schannel: renegotiating SSL/TLS connection
* schannel: SSL/TLS connection renegotiated
* schannel: remote party requests renegotiation
* schannel: renegotiating SSL/TLS connection
* schannel: SSL/TLS connection renegotiated
< HTTP/1.1 200 OK

< Server: nginx

< Date: Fri, 11 Dec 2026 07:56:05 GMT

< Content-Type: application/json; charset=utf-8

< Content-Length: 75

< Connection: keep-alive

< X-Powered-By: Express

< ETag: W/"4b-l020qppxjy4mcEPZ7rQt0T/xUmY"

< Strict-Transport-Security: max-age=31536000; includeSubDomains

< X-Content-Type-Options: nosniff

< X-Frame-Options: DENY

< 

* Connection #0 to host app.daw.local:443 left intact
HTTP/1.1 200 OK
Server: nginx
Date: Fri, 11 Dec 2026 07:56:05 GMT
Content-Type: application/json; charset=utf-8
Content-Length: 75
Connection: keep-alive
X-Powered-By: Express
ETag: W/"4b-l020qppxjy4mcEPZ7rQt0T/xUmY"
Strict-Transport-Security: max-age=31536000; includeSubDomains
X-Content-Type-Options: nosniff
X-Frame-Options: DENY
```

**Interpretación:** La respuesta es `200 OK` e incluye HSTS (obliga a usar HTTPS), `nosniff` (impide adivinar el tipo de contenido) y `X-Frame-Options: DENY` (bloquea la carga en marcos). El `curl` de Windows solo ofrece HTTP/1.1 y no muestra la versión TLS ni el certificado, por eso se repite la prueba desde un contenedor:

```text
$ docker run --rm --add-host app.daw.local:host-gateway curlimages/curl -kIv https://app.daw.local/api/health
[PEGAR AQUÍ TU SALIDA]
```

#### Prueba 4: proxy hacia la app

```text
$ curl -sS -k --resolve app.daw.local:443:127.0.0.1 https://app.daw.local/api/info
{"modulo":"0614 - Despliegue de Aplicaciones Web","entorno":"Laboratorio Integrador","hostname":"141f112528b5","protocolo_recibido":"https","ip_cliente_propagada":"172.23.0.1","headers":{"host":"app.daw.local","x-forwarded-for":"172.23.0.1","x-forwarded-proto":"https"}}
```

**Interpretación:** `protocolo_recibido` y `x-forwarded-proto` valen `https`, aunque el tramo interno va por HTTP: Express confía en las cabeceras del proxy (`trust proxy`). La IP propagada, `172.23.0.1`, es la que Nginx ve como origen en la red de Docker.

#### Prueba 5: aislamiento y usuario

```text
$ curl -sS -I http://127.0.0.1:3000/api/health
curl: (7) Failed to connect to 127.0.0.1:3000 after 2032 ms: Could not connect to server

$ docker exec daw0614_app whoami
node
```

**Interpretación:** La conexión al puerto 3000 del host falla porque no está publicado: a la app solo se llega a través del proxy. El proceso se ejecuta como `node`, no como `root`.

#### Prueba 6: logs JSON

```text
$ tail -n 5 logs/nginx/app_access.json.log
{"time":"2026-12-11T07:56:05+00:00","remote_addr":"172.23.0.1","request_method":"HEAD","request_uri":"/api/health","status":301,"body_bytes_sent":0,"request_time":0.000,"http_referrer":"","http_user_agent":"curl/8.21.0","upstream_addr":"","upstream_response_time":"","upstream_status":""}
{"time":"2026-12-11T07:56:05+00:00","remote_addr":"172.23.0.1","request_method":"HEAD","request_uri":"/api/health","status":200,"body_bytes_sent":0,"request_time":0.002,"http_referrer":"","http_user_agent":"curl/8.21.0","upstream_addr":"172.22.0.2:3000","upstream_response_time":"0.001","upstream_status":"200"}
{"time":"2026-12-11T07:56:05+00:00","remote_addr":"172.23.0.1","request_method":"GET","request_uri":"/api/info","status":200,"body_bytes_sent":270,"request_time":0.003,"http_referrer":"","http_user_agent":"curl/8.21.0","upstream_addr":"172.22.0.2:3000","upstream_response_time":"0.002","upstream_status":"200"}
```
 
## 4. Registros
 
- `access_log`: `logs/nginx/app_access.json.log`, en JSON con `escape=json`, incluye latencia (`request_time`, `upstream_response_time`) y estado del backend.
- `error_log`: `/var/log/nginx/error.log` (nivel `warn`), en texto, para diagnosticar fallos del proxy.
 
## 5. Recomendaciones para producción real
 
1. **Certificados:** sustituir el autofirmado por Let's Encrypt con certbot (requiere un dominio público; `.local` no sirve) y automatizar la renovación y la recarga de Nginx.
2. **Secretos:** entregar la clave privada mediante Docker Secrets (Swarm, o `secrets` de Compose) o HashiCorp Vault, con permisos mínimos y rotación.
3. **Observabilidad:** recoger el log JSON con Grafana Alloy hacia Loki, o con Filebeat hacia Elasticsearch/Kibana; alertar sobre errores 5xx y latencia.
4. **Rotación de logs:** configurar `logrotate` para evitar llenar el disco.
5. **Endurecimiento:** fijar las imágenes por digest, usar `package-lock.json` con `npm ci`, añadir `Content-Security-Policy` y `Referrer-Policy`, limitar peticiones (`limit_req`), definir límites de CPU y memoria y desactivar `x-powered-by` en Express.

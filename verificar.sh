#!/usr/bin/env bash
# Ejecuta las 6 pruebas de verificación y guarda las salidas en evidencias.md
cd "$(dirname "$0")" || exit 1
OUT=evidencias.md
R80="--resolve app.daw.local:80:127.0.0.1"
R443="--resolve app.daw.local:443:127.0.0.1"

run() {
  printf '\n$ %s\n' "$1"
  eval "$1" 2>&1
}
prueba() {
  echo "#### Prueba $1"
  echo '```text'
  shift
  for c in "$@"; do run "$c"; done
  echo '```'
  echo
}

{
  prueba "1: estado y salud" "docker compose up -d --build" "docker compose ps"
  prueba "2: redirección HTTP a HTTPS" "curl -sS -I $R80 http://app.daw.local/api/health"
  prueba "3: TLS y cabeceras" "curl -sS -kIv $R443 https://app.daw.local/api/health"
  prueba "4: proxy hacia la app" "curl -sS -k $R443 https://app.daw.local/api/info"
  prueba "5: aislamiento y usuario" "curl -sS -I http://127.0.0.1:3000/api/health" "docker exec daw0614_app whoami"
  prueba "6: logs JSON" "tail -n 5 logs/nginx/app_access.json.log"
} | tee "$OUT"

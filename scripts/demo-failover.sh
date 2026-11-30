#!/bin/bash
# Manda una petición cada medio segundo al balanceador y muestra qué nodo respondió.
# Uso: ./scripts/demo-failover.sh    (Ctrl+C para detener)
# -k porque WSL no tiene instalada la CA de mkcert (el navegador de Windows sí)
URL="https://tutorias.local/api/salud"
n=1
while true; do
  resp=$(curl -sk -o /tmp/resp.json -w "%{http_code}" "$URL")
  nodo=$(grep -o '"nodo":"[^"]*"' /tmp/resp.json 2>/dev/null | cut -d'"' -f4)
  echo "$(date +%H:%M:%S)  peticion #$n  HTTP $resp  atendida por: ${nodo:-NINGUNO}"
  n=$((n+1))
  sleep 0.5
done

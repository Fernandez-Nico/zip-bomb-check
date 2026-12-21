#!/usr/bin/env bash
set -euo pipefail

MAX_RATIO=20          # Ratio máximo permitido (descomprimido / comprimido)
MAX_ENTRIES=5000      # Máximo de archivos dentro del paquete
MAX_UNCOMPRESSED_MB=512
QUIET=0
FILE_PATH=""

show_help() {
  cat <<'EOF'
Uso: ./zip-bomb-check.sh [opciones] <archivo.zip|.tar.gz|.tgz>

Inspecciona el ratio de compresión y el tamaño declarado de un archivo
comprimido antes de extraerlo (sin descomprimir el contenido en disco).

Opciones:
  -r, --max-ratio RATIO     Umbral de ratio descomprimido/comprimido (defecto: 20)
  -e, --max-entries N       Máximo de entradas permitidas (defecto: 5000)
  -m, --max-mb MB           Tamaño máximo descomprimido en MB (defecto: 512)
  -q, --quiet               Salida mínima (OK / WARN / BLOCK)
  -h, --help                Muestra esta ayuda

Códigos de salida:
  0  Seguro (OK)
  1  Error de uso, archivo inexistente o falta de herramientas
  2  Sospechoso o bloqueado (supera umbrales)
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -r|--max-ratio)
      MAX_RATIO="${2:-}"
      shift 2
      ;;
    -e|--max-entries)
      MAX_ENTRIES="${2:-}"
      shift 2
      ;;
    -m|--max-mb)
      MAX_UNCOMPRESSED_MB="${2:-}"
      shift 2
      ;;
    -q|--quiet)
      QUIET=1
      shift
      ;;
    -h|--help)
      show_help
      exit 0
      ;;
    -*)
      echo "Error: opción desconocida '$1'" >&2
      show_help
      exit 1
      ;;
    *)
      if [ -n "$FILE_PATH" ]; then
        echo "Error: indica un solo archivo." >&2
        exit 1
      fi
      FILE_PATH="$1"
      shift
      ;;
  esac
done

if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
  echo "Error: archivo no encontrado o no especificado." >&2
  exit 1
fi

COMPRESSED_BYTES="$(wc -c < "$FILE_PATH" | tr -d '[:space:]')"
[ "$COMPRESSED_BYTES" -gt 0 ] || { echo "Error: archivo vacío." >&2; exit 1; }

UNCOMPRESSED_BYTES=0
ENTRIES=0
FORMAT="desconocido"

case "${FILE_PATH,,}" in
  *.zip)
    FORMAT="zip"
    if command -v unzip >/dev/null 2>&1; then
      # Lee totales de la última línea de `unzip -l`
      PARSED="$(unzip -l "$FILE_PATH" 2>/dev/null | awk '
        /^[[:space:]]*[0-9]+[[:space:]]+[0-9]+ files?$/ {
          bytes = $1; files = $2;
        }
        END {
          if (files != "") print bytes, files;
        }
      ')"
      if [ -n "$PARSED" ]; then
        UNCOMPRESSED_BYTES="$(printf '%s' "$PARSED" | awk '{print $1}')"
        ENTRIES="$(printf '%s' "$PARSED" | awk '{print $2}')"
      fi
    elif command -v python3 >/dev/null 2>&1; then
      PARSED="$(python3 - "$FILE_PATH" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], 'r') as zf:
    infos = zf.infolist()
    print(sum(i.file_size for i in infos), len(infos))
PY
)"
      UNCOMPRESSED_BYTES="$(printf '%s' "$PARSED" | awk '{print $1}')"
      ENTRIES="$(printf '%s' "$PARSED" | awk '{print $2}')"
    else
      echo "Error: se requiere 'unzip' o 'python3' para analizar ZIP." >&2
      exit 1
    fi
    ;;
  *.tar.gz|*.tgz)
    FORMAT="tar.gz"
    if command -v gzip >/dev/null 2>&1 && gzip -l "$FILE_PATH" >/dev/null 2>&1; then
      UNCOMPRESSED_BYTES="$(gzip -l "$FILE_PATH" | awk 'NR==2 {print $2}')"
    fi
    if command -v tar >/dev/null 2>&1; then
      ENTRIES="$(tar -ztvf "$FILE_PATH" 2>/dev/null | wc -l | tr -d '[:space:]')"
    fi
    if [ "$UNCOMPRESSED_BYTES" -eq 0 ] && command -v python3 >/dev/null 2>&1; then
      PARSED="$(python3 - "$FILE_PATH" <<'PY'
import sys, tarfile
with tarfile.open(sys.argv[1], 'r:gz') as tf:
    members = tf.getmembers()
    print(sum(m.size for m in members), len(members))
PY
)"
      UNCOMPRESSED_BYTES="$(printf '%s' "$PARSED" | awk '{print $1}')"
      ENTRIES="$(printf '%s' "$PARSED" | awk '{print $2}')"
    fi
    ;;
  *)
    echo "Error: formato no soportado (usa .zip, .tar.gz o .tgz)." >&2
    exit 1
    ;;
esac

MAX_BYTES=$((MAX_UNCOMPRESSED_MB * 1024 * 1024))
RATIO="$(awk -v u="$UNCOMPRESSED_BYTES" -v c="$COMPRESSED_BYTES" 'BEGIN { printf "%.2f", (c > 0 ? u / c : 0) }')"
UNCOMP_MB="$(awk -v u="$UNCOMPRESSED_BYTES" 'BEGIN { printf "%.2f", u / (1024 * 1024) }')"
COMP_KB="$(awk -v c="$COMPRESSED_BYTES" 'BEGIN { printf "%.2f", c / 1024 }')"

STATUS="OK"
REASONS=()

if awk -v r="$RATIO" -v max="$MAX_RATIO" 'BEGIN { exit !(r > max) }'; then
  REASONS+=("ratio ${RATIO}x supera el límite ${MAX_RATIO}x")
fi
if [ "$ENTRIES" -gt "$MAX_ENTRIES" ]; then
  REASONS+=("entradas (${ENTRIES}) superan el límite ${MAX_ENTRIES}")
fi
if [ "$UNCOMPRESSED_BYTES" -gt "$MAX_BYTES" ]; then
  REASONS+=("tamaño descomprimido (${UNCOMP_MB} MB) supera ${MAX_UNCOMPRESSED_MB} MB")
fi

if [ "${#REASONS[@]}" -gt 0 ]; then
  if awk -v r="$RATIO" -v max="$MAX_RATIO" 'BEGIN { exit !(r >= max * 5) }' || [ "$UNCOMPRESSED_BYTES" -gt $((MAX_BYTES * 4)) ]; then
    STATUS="BLOCK"
  else
    STATUS="WARN"
  fi
fi

if [ "$QUIET" -eq 1 ]; then
  printf "%s\n" "$STATUS"
else
  printf "Archivo      : %s (%s)\n" "$FILE_PATH" "$FORMAT"
  printf "Comprimido   : %s KB\n" "$COMP_KB"
  printf "Descomprimido: %s MB\n" "$UNCOMP_MB"
  printf "Entradas     : %s\n" "$ENTRIES"
  printf "Ratio        : %sx (límite: %sx)\n" "$RATIO" "$MAX_RATIO"
  printf "Veredicto    : %s\n" "$STATUS"
  if [ "${#REASONS[@]}" -gt 0 ]; then
    printf "Motivos:\n"
    for reason in "${REASONS[@]}"; do
      printf "  - %s\n" "$reason"
    done
  fi
fi

if [ "$STATUS" = "OK" ]; then
  exit 0
else
  exit 2
fi
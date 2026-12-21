<div align="center">

<h1><code>zip-bomb-check</code></h1>
<p><strong>Inspector defensivo de archivos comprimidos antes de extraerlos.</strong></p>
<p>Construido en Bash · Compatible con Linux y Git Bash · Análisis 100% local</p>

![Bash](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![Platform](https://img.shields.io/badge/OS-Linux%20%7C%20Git%20Bash-0078D6?style=flat-square)
![Formats](https://img.shields.io/badge/Formats-ZIP%20%7C%20TAR.GZ-009688?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-181717?style=flat-square)

</div>

---

## ¿Qué hace `zip-bomb-check`?

Inspecciona el **ratio de compresión**, el **número de entradas** y el **tamaño descomprimido declarado** de un archivo `.zip`, `.tar.gz` o `.tgz` **sin descomprimir su contenido en disco**, devolviendo un veredicto claro (`OK`, `WARN` o `BLOCK`) para evitar llenar el almacenamiento o colapsar procesos con bombas de descompresión.

- **Sin extracción:** lee únicamente los metadatos del archivo comprimido.
- **100% local:** no realiza conexiones de red ni sube archivos a terceros.
- **Umbrales configurables:** puedes ajustar ratio máximo, límite de archivos y tamaño descomprimido en MB.
- **Integrable en scripts:** incluye modo silencioso (`-q`) y códigos de salida estandarizados (`0`, `1`, `2`).

> **Nota de seguridad:** las cabeceras de un archivo `.zip` o `gzip` pueden ser manipuladas de forma maliciosa. Esta herramienta actúa como una **primera barrera rápida**, no como un antivirus ni una garantía absoluta frente a archivos artesanales.

---

## Requisitos

- **Bash** (Linux, macOS o **Git Bash** en Windows)
- Para `.zip`: `unzip` o `python3`
- Para `.tar.gz` / `.tgz`: `gzip` y `tar` (o `python3` como respaldo)

---

## Instalación y uso

```bash
git clone https://github.com/Fernandez-Nico/zip-bomb-check.git
cd zip-bomb-check
chmod +x zip-bomb-check.sh
```

### Ejemplos

```bash
# Análisis estándar con umbrales por defecto
./zip-bomb-check.sh archivo.tar.gz

# Forzar un ratio máximo más estricto (ej. 10x)
./zip-bomb-check.sh -r 10 archivo.zip

# Modo silencioso (ideal para automatización: imprime solo OK / WARN / BLOCK)
./zip-bomb-check.sh -q archivo.tar.gz

# Mostrar ayuda
./zip-bomb-check.sh --help
```

### Salida de ejemplo

```text
$ ./zip-bomb-check.sh -r 10 zeros.tar.gz
Archivo      : zeros.tar.gz (tar.gz)
Comprimido   : 19.99 KB
Descomprimido: 20.01 MB
Entradas     : 1
Ratio        : 1025.00x (límite: 10x)
Veredicto    : BLOCK
Motivos:
  - ratio 1025.00x supera el límite 10x
```

---

## Opciones y códigos de salida

| Flag / Código | Descripción |
| :--- | :--- |
| `-r`, `--max-ratio RATIO` | Umbral de ratio descomprimido/comprimido (por defecto: `20`). |
| `-e`, `--max-entries N` | Máximo de entradas permitidas dentro del paquete (por defecto: `5000`). |
| `-m`, `--max-mb MB` | Tamaño máximo descomprimido en MB (por defecto: `512`). |
| `-q`, `--quiet` | Salida mínima: imprime únicamente `OK`, `WARN` o `BLOCK`. |
| `-h`, `--help` | Muestra la ayuda y ejemplos de uso. |
| `exit 0` | Seguro (`OK`). |
| `exit 1` | Error de uso, archivo no encontrado o falta de herramientas. |
| `exit 2` | Sospechoso (`WARN`) o bloqueado (`BLOCK`) por superar umbrales. |

---

## Licencia

Distribuido bajo la licencia **MIT**.

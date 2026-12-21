<div align="center">

<h1><code>zip-bomb-check</code></h1>
<p><strong>Inspector defensivo de archivos comprimidos antes de extraerlos.</strong></p>
<p>Bash (Linux / Git Bash) · PowerShell nativo (Windows) · Analisis 100% local</p>

![Bash](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![PowerShell](https://img.shields.io/badge/Shell-PowerShell-5391FE?style=flat-square&logo=powershell&logoColor=white)
![Platform](https://img.shields.io/badge/OS-Linux%20%7C%20Windows%20%7C%20Git%20Bash-0078D6?style=flat-square)
![Formats](https://img.shields.io/badge/Formats-ZIP%20%7C%20TAR.GZ-009688?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-181717?style=flat-square)

</div>

---

## Que hace `zip-bomb-check`

Inspecciona el **ratio de compresion**, el **numero de entradas** y el **tamano descomprimido declarado** de un archivo comprimido **sin extraer su contenido en disco**, devolviendo un veredicto (`OK`, `WARN` o `BLOCK`) para reducir el riesgo de llenar almacenamiento o saturar procesos ante posibles bombas de descompresion.

* Sin extraccion: lee unicamente los metadatos del paquete.
* 100% local: no realiza peticiones de red ni envia archivos a terceros.
* Umbrales configurables: ratio maximo, limite de entradas y tamano descomprimido en MB.
* Doble implementacion: `zip-bomb-check.sh` (Bash) y `windows/zip-bomb-check.ps1` (PowerShell) con codigos de salida `0`, `1` y `2`.

> Nota de seguridad: las cabeceras de archivos `.zip` o `gzip` pueden falsificarse o manipularse. Es una primera barrera rapida, no un antivirus.

---

## Estructura del repositorio

~~~text
zip-bomb-check/
├── zip-bomb-check.sh         # CLI en Bash (Linux / Git Bash: .zip, .tar.gz, .tgz)
├── windows/
│   └── zip-bomb-check.ps1    # CLI nativo en PowerShell (Windows: solo .zip)
├── .gitignore
└── README.md
~~~

---

## Requisitos

* **Bash:** Linux, macOS o Git Bash. Para `.zip`: `unzip` o `python3`. Para `.tar.gz` / `.tgz`: `gzip` y `tar` (o `python3`).
* **PowerShell:** Windows PowerShell 5.1 o PowerShell 7+ con `System.IO.Compression.FileSystem`. Solo soporta `.zip`.

---

## Instalacion y uso

### Bash / Git Bash

~~~bash
git clone https://github.com/Fernandez-Nico/zip-bomb-check.git
cd zip-bomb-check
chmod +x zip-bomb-check.sh

./zip-bomb-check.sh archivo.tar.gz
./zip-bomb-check.sh -r 10 archivo.zip
./zip-bomb-check.sh -q archivo.tar.gz
./zip-bomb-check.sh --help
~~~

### Instalacion en Windows (PowerShell)

~~~powershell
git clone https://github.com/Fernandez-Nico/zip-bomb-check.git
cd zip-bomb-check

Unblock-File .\windows\zip-bomb-check.ps1

$binDir = "$env:LOCALAPPDATA\Programs\zip-bomb-check"
New-Item -ItemType Directory -Force -Path $binDir | Out-Null
Copy-Item .\windows\zip-bomb-check.ps1 "$binDir\zip-bomb-check.ps1" -Force

@'
@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\Programs\zip-bomb-check\zip-bomb-check.ps1" %*
'@ | Set-Content -Path "$binDir\zip-bomb-check.cmd" -Encoding ASCII

$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -notlike "*$binDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$userPath;$binDir", "User")
}
~~~

### Uso en Windows (PowerShell)

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\zip-bomb-check.ps1 -Path .\archivo.zip
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\zip-bomb-check.ps1 -Path .\archivo.zip -MaxRatio 10 -Quiet
zip-bomb-check.cmd -Path .\archivo.zip -Quiet
~~~

> Desde Git Bash, usa barras normales en `-File ./windows/zip-bomb-check.ps1` y pasa la ruta con `$(cygpath -w "$PWD/archivo.zip")`.

---

## Opciones y codigos de salida

| Bash | PowerShell | Descripcion |
| :--- | :--- | :--- |
| `-r`, `--max-ratio RATIO` | `-MaxRatio` | Ratio maximo descomprimido/comprimido (defecto: `20`). |
| `-e`, `--max-entries N` | `-MaxEntries` | Maximo de entradas permitidas (defecto: `5000`). |
| `-m`, `--max-mb MB` | `-MaxMb` | Tamano maximo descomprimido en MB (defecto: `512`). |
| `-q`, `--quiet` | `-Quiet` | Salida minima: `OK`, `WARN` o `BLOCK`. |
| `exit 0` | `exit 0` | Seguro (`OK`). |
| `exit 1` | `exit 1` | Error de uso, archivo inexistente, vacio o formato no soportado. |
| `exit 2` | `exit 2` | Sospechoso (`WARN`) o bloqueado (`BLOCK`). |

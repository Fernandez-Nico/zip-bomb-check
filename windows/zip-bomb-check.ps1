[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Path,

    [double]$MaxRatio = 20,
    [int]$MaxEntries = 5000,
    [double]$MaxMb = 512,
    [switch]$Quiet
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    [Console]::Error.WriteLine("Error: archivo no encontrado.")
    exit 1
}

$resolvedPath = (Resolve-Path -LiteralPath $Path).Path
$extension = [System.IO.Path]::GetExtension($resolvedPath).ToLowerInvariant()

if ($extension -ne ".zip") {
    [Console]::Error.WriteLine("Error: la versión de PowerShell solo soporta archivos .zip.")
    exit 1
}

Add-Type -AssemblyName System.IO.Compression.FileSystem

$fileInfo = Get-Item -LiteralPath $resolvedPath
$compressedBytes = [double]$fileInfo.Length

if ($compressedBytes -le 0) {
    [Console]::Error.WriteLine("Error: archivo vacío.")
    exit 1
}

$uncompressedBytes = 0.0
$entriesCount = 0

$archive = [System.IO.Compression.ZipFile]::OpenRead($resolvedPath)
try {
    $entriesCount = $archive.Entries.Count
    foreach ($entry in $archive.Entries) {
        $uncompressedBytes += [double]$entry.Length
    }
}
finally {
    $archive.Dispose()
}

$maxBytes = $MaxMb * 1MB
$ratio = if ($compressedBytes -gt 0) { [math]::Round($uncompressedBytes / $compressedBytes, 2) } else { 0 }
$uncompMb = [math]::Round($uncompressedBytes / 1MB, 2)
$compKb = [math]::Round($compressedBytes / 1KB, 2)

$reasons = New-Object System.Collections.Generic.List[string]
if ($ratio -gt $MaxRatio) {
    $reasons.Add("ratio ${ratio}x supera el límite ${MaxRatio}x")
}
if ($entriesCount -gt $MaxEntries) {
    $reasons.Add("entradas ($entriesCount) superan el límite $MaxEntries")
}
if ($uncompressedBytes -gt $maxBytes) {
    $reasons.Add("tamaño descomprimido ($uncompMb MB) supera $MaxMb MB")
}

$status = "OK"
if ($reasons.Count -gt 0) {
    if (($ratio -ge ($MaxRatio * 5)) -or ($uncompressedBytes -gt ($maxBytes * 4))) {
        $status = "BLOCK"
    } else {
        $status = "WARN"
    }
}

if ($Quiet) {
    Write-Output $status
} else {
    Write-Output "Archivo      : $Path (zip)"
    Write-Output "Comprimido   : $compKb KB"
    Write-Output "Descomprimido: $uncompMb MB"
    Write-Output "Entradas     : $entriesCount"
    Write-Output "Ratio        : ${ratio}x (límite: ${MaxRatio}x)"
    Write-Output "Veredicto    : $status"
    if ($reasons.Count -gt 0) {
        Write-Output "Motivos:"
        foreach ($r in $reasons) {
            Write-Output "  - $r"
        }
    }
}

if ($status -eq "OK") { exit 0 } else { exit 2 }

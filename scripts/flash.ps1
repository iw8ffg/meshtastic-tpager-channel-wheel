<#
.SYNOPSIS
    Writes the firmware to a LilyGo T-LoRa Pager connected over USB.

.DESCRIPTION
    Default mode (update): writes only the application partition at 0x10000.
    Channels, keys, node name and the rest of the configuration are kept.

    -Factory mode: writes the full factory image at 0x0. This ERASES the configuration.
    Use it for a first install or when coming from a much older firmware.

.PARAMETER Port
    Serial port of the T-Pager, e.g. COM7 (see Device Manager > Ports).

.PARAMETER Firmware
    Path to the .bin file. Default: the matching file in the "out" folder.

.PARAMETER Factory
    Write the full factory image (erases the configuration).

.EXAMPLE
    .\scripts\flash.ps1 -Port COM7
#>
param(
    [Parameter(Mandatory = $true)][string]$Port,
    [string]$Firmware,
    [switch]$Factory,
    [string]$PioDir = 'C:\p'
)

$ErrorActionPreference = 'Stop'
$out = Join-Path (Split-Path $PSScriptRoot -Parent) 'out'

if (-not $Firmware) {
    $pattern = if ($Factory) { 'firmware-tlora-pager-*.factory.bin' } else { 'firmware-tlora-pager-*.bin' }
    $Firmware = Get-ChildItem $out -Filter $pattern -ErrorAction SilentlyContinue |
        Where-Object { $Factory -or $_.Name -notlike '*.factory.bin' } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $Firmware -or -not (Test-Path $Firmware)) {
    throw "Firmware file not found. Build it with scripts\build.ps1 or pass -Firmware <path to .bin>."
}

# Use esptool from the PlatformIO environment if present, otherwise the one installed with pip.
$penvPython = Join-Path $PioDir 'penv\Scripts\python.exe'
$python = if (Test-Path $penvPython) { $penvPython } else { 'python' }
& $python -m esptool version *> $null
if ($LASTEXITCODE -ne 0) {
    python -m pip install --user --quiet esptool
    $python = 'python'
}

$offset = if ($Factory) { '0x0' } else { '0x10000' }
$images = @($offset, $Firmware)
if ($Factory) {
    # A full install also writes the file system partition, as the official web flasher does.
    $littlefs = Get-ChildItem (Split-Path $Firmware -Parent) -Filter 'littlefs-tlora-pager-*.bin' -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
    if ($littlefs) { $images += @('0xc90000', $littlefs) }
}
Write-Host "Writing to $Port : $($images -join ' ')"
& $python -m esptool --chip esp32s3 --port $Port --baud 921600 write_flash @images
if ($LASTEXITCODE -ne 0) {
    throw 'Flashing failed. Close any app using the port and check the cable; see README > Troubleshooting.'
}
Write-Host 'Done. The T-Pager restarts by itself.'

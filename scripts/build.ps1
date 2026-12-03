<#
.SYNOPSIS
    Builds Meshtastic firmware for the LilyGo T-LoRa Pager with the channel-wheel patch applied.

.DESCRIPTION
    1. Clones meshtastic/firmware at the tested commit (or the ref given with -Ref).
    2. Applies patches/tpager-channel-wheel.patch.
    3. Builds the "tlora-pager" PlatformIO environment.
    4. Copies the resulting .bin files to the "out" folder.

    Run it from a normal (non-administrator) Windows PowerShell, not from Git Bash/MSYS:
    the ESP-IDF build refuses to run inside MSYS/MinGW shells.

.PARAMETER Ref
    Git commit, tag or branch of meshtastic/firmware to build. Default: the tested commit.

.PARAMETER PioDir
    PlatformIO home folder. Keep it short (default C:\p): the ESP32 toolchain contains
    paths longer than Windows' 260-character limit.

.PARAMETER WorkDir
    Where the firmware source is cloned. Default: .\work next to this repository.
#>
param(
    [string]$Ref = 'bbd48f730296a0c8775ac8b2286463048444c2c9',
    [string]$PioDir = 'C:\p',
    [string]$WorkDir = (Join-Path (Split-Path $PSScriptRoot -Parent) 'work')
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
$patch = Join-Path $repoRoot 'patches\tpager-channel-wheel.patch'
$src = Join-Path $WorkDir 'firmware'
$out = Join-Path $repoRoot 'out'

function Invoke-Checked([scriptblock]$Block, [string]$What) {
    & $Block
    if ($LASTEXITCODE -ne 0) { throw "$What failed (exit code $LASTEXITCODE)" }
}

# --- Tools -----------------------------------------------------------------
foreach ($tool in 'git', 'python') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "'$tool' was not found in PATH. Install it first (see README)."
    }
}
Invoke-Checked { python -m pip install --user --quiet "platformio==6.2.0" } 'Installing PlatformIO'

# --- Source ----------------------------------------------------------------
if (-not (Test-Path $src)) {
    New-Item -ItemType Directory -Force $WorkDir | Out-Null
    Invoke-Checked { git clone https://github.com/meshtastic/firmware.git $src } 'git clone'
}
Push-Location $src
try {
    Invoke-Checked { git fetch origin } 'git fetch'
    Invoke-Checked { git checkout --force $Ref } "git checkout $Ref"
    Invoke-Checked { git submodule update --init --recursive } 'git submodule update'

    git apply --check $patch
    if ($LASTEXITCODE -eq 0) {
        Invoke-Checked { git apply $patch } 'Applying patch'
    } else {
        git apply --check --reverse $patch
        if ($LASTEXITCODE -ne 0) {
            throw "The patch does not apply to $Ref. Use the tested commit or update the patch."
        }
        Write-Host 'Patch already applied.'
    }

    # --- Build -------------------------------------------------------------
    $env:PLATFORMIO_CORE_DIR = $PioDir
    $env:PYTHONIOENCODING = 'utf-8'

    # The ESP32 platform creates its own Python environment in $PioDir\penv.
    # Some PlatformIO versions installed there (6.2.0.post1) fail the platform's
    # version check, so it is pinned to 6.2.0 before and, if needed, after the first run.
    $penvPython = Join-Path $PioDir 'penv\Scripts\python.exe'
    if (Test-Path $penvPython) {
        & $penvPython -m pip install --quiet "platformio==6.2.0"
    }

    python -m platformio run -e tlora-pager
    if ($LASTEXITCODE -ne 0 -and (Test-Path $penvPython)) {
        Write-Host 'Build failed: pinning PlatformIO 6.2.0 in the platform environment and retrying...'
        & $penvPython -m pip install --quiet "platformio==6.2.0"
        Invoke-Checked { python -m platformio run -e tlora-pager } 'Build'
    } elseif ($LASTEXITCODE -ne 0) {
        throw "Build failed (exit code $LASTEXITCODE)"
    }

    # --- Output ------------------------------------------------------------
    New-Item -ItemType Directory -Force $out | Out-Null
    Copy-Item (Join-Path $src '.pio\build\tlora-pager\*.bin') $out -Force

    # --- Zip for the Meshtastic web flasher (flasher.meshtastic.org) --------
    # For an uploaded zip the flasher looks files up by their legacy names:
    #   firmware-<board>-<ver>.bin         full image, written at 0x0 (full install)
    #   firmware-<board>-<ver>-update.bin  application only, at 0x10000 (update)
    #   bleota-s3.bin                      OTA loader for the second app partition
    #   littlefs-<board>-<ver>.bin         file system
    # The OTA loader is not built here: it is the official Meshtastic one.
    $factory = Get-ChildItem $out -Filter 'firmware-tlora-pager-*.factory.bin' | Select-Object -First 1
    if ($factory) {
        $ver = $factory.Name -replace '^firmware-tlora-pager-', '' -replace '\.factory\.bin$', ''
        $stage = Join-Path $WorkDir 'webflasher'
        Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue
        New-Item -ItemType Directory -Force $stage | Out-Null
        Copy-Item $factory.FullName (Join-Path $stage "firmware-tlora-pager-$ver.bin")
        Copy-Item (Join-Path $out "firmware-tlora-pager-$ver.bin") (Join-Path $stage "firmware-tlora-pager-$ver-update.bin")
        Copy-Item (Join-Path $out "littlefs-tlora-pager-$ver.bin") $stage
        Invoke-WebRequest -UseBasicParsing -OutFile (Join-Path $stage 'bleota-s3.bin') `
            'https://github.com/meshtastic/esp32-unified-ota/releases/latest/download/mt-esp32s3-ota.bin'
        $zip = Join-Path $out "firmware-tlora-pager-$ver-webflasher.zip"
        Remove-Item $zip -ErrorAction SilentlyContinue
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::CreateFromDirectory($stage, $zip)
    }

    Write-Host "Done. Firmware files are in: $out"
    Get-ChildItem $out -Include *.bin, *.zip -Recurse | Select-Object Name, Length | Format-Table -AutoSize
} finally {
    Pop-Location
}

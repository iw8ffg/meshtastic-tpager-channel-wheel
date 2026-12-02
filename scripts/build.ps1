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
    [string]$Ref = '1f7796173bd67a706ff630533d43a6ef3dc5ee27',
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
    Write-Host "Done. Firmware files are in: $out"
    Get-ChildItem $out -Filter *.bin | Select-Object Name, Length | Format-Table -AutoSize
} finally {
    Pop-Location
}

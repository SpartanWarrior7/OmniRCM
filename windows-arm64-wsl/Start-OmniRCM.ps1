# Start-OmniRCM.ps1
#
# Runs OmniRCM on Windows on ARM (ARM64) by using the official Linux ARM64 build
# inside WSL 2, and forwarding the Switch's RCM USB device (NVIDIA APX, 0955:7321)
# into WSL with usbipd-win. No libusbK / Windows kernel driver is needed, which
# matters because libusbK.sys has no ARM64 build.
#
# Requirements: WSL 2 with an ARM64 distro (default: Ubuntu) and usbipd-win
#   winget install --id dorssel.usbipd-win
#
# Usage: double-click Start-OmniRCM.cmd, or
#   powershell -ExecutionPolicy Bypass -File Start-OmniRCM.ps1 [-Distro Ubuntu] [-Update]

param(
    [string]$Distro = 'Ubuntu',
    [switch]$Update   # re-run setup to fetch the latest OmniRCM release
)

$ErrorActionPreference = 'Stop'
$HwId = '0955:7321'
$App  = '$HOME/OmniRCM/OmniRCM-linux-arm64'

if (-not (Get-Command usbipd -ErrorAction SilentlyContinue)) {
    Write-Host 'usbipd-win is not installed. Install it with:'
    Write-Host '  winget install --id dorssel.usbipd-win'
    exit 1
}

# 0. First run (or -Update): install OmniRCM inside WSL.
# (--exec runs the command directly, without an extra shell mangling the args.)
$installed = wsl -d $Distro --exec bash -c "test -x $App && echo yes"
if ($Update -or $installed -ne 'yes') {
    Write-Host "Installing OmniRCM inside WSL ($Distro)..."
    $setup = wsl -d $Distro --exec wslpath -a (Join-Path $PSScriptRoot 'setup-wsl.sh')
    # tr strips CRLF in case the repo was checked out with Windows line endings.
    wsl -d $Distro --exec bash -o pipefail -c "tr -d '\r' < '$setup' | bash"
    if ($LASTEXITCODE -ne 0) { Write-Host 'Setup failed.'; exit 1 }
}

# 1. One-time: allow usbipd to share the APX device with WSL on ANY USB port.
#    (A plain 'usbipd bind' only covers the port it was run on, and the APX
#    device has no serial number, so every port counts as a new device.)
#    Adding the policy needs admin, so Windows asks once.
$hasPolicy = usbipd policy list | Select-String -SimpleMatch $HwId |
    Where-Object { $_ -match '\bAllow\b' -and $_ -match '\bAutoBind\b' }
if (-not $hasPolicy) {
    Write-Host 'Allowing usbipd to share the Switch RCM device on any port (one-time, admin prompt)...'
    Start-Process usbipd -Verb RunAs -Wait -WindowStyle Hidden `
        -ArgumentList @('policy', 'add', '--effect', 'Allow', '--operation', 'AutoBind', '--hardware-id', $HwId)
}

# 2. Wait for the Switch to show up in RCM mode.
if (-not (usbipd list | Select-String -SimpleMatch $HwId)) {
    Write-Host 'Waiting for the Switch... put it in RCM and plug it in via USB.'
    while (-not (usbipd list | Select-String -SimpleMatch $HwId)) { Start-Sleep -Seconds 1 }
}

# 3. Make sure the WSL VM is running (usbipd can only attach to a running VM).
wsl -d $Distro --exec true

# 4. Keep the APX device attached to WSL, re-attaching whenever the Switch
#    is re-plugged or re-enters RCM. Runs hidden until OmniRCM closes.
$attach = Start-Process usbipd -PassThru -WindowStyle Hidden `
    -ArgumentList @('attach', '--wsl', '--hardware-id', $HwId, '--auto-attach')

# 5. Run OmniRCM (the window shows up through WSLg). Blocks until it is closed.
try {
    wsl -d $Distro --cd '~' --exec bash -c "exec $App"
}
finally {
    if ($attach -and -not $attach.HasExited) { Stop-Process -Id $attach.Id -Force }
    usbipd detach --hardware-id $HwId 2>$null | Out-Null
}

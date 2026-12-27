# Windows 11 setup. Safe to run again. Run it in a normal (not admin) terminal:
#   powershell -ExecutionPolicy Bypass -File .\windows\setup.ps1
#Requires -Version 5.1
#Requires -PSEdition Desktop
$ErrorActionPreference = 'Stop'
$failed = @()

$identity = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if ($identity.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this in a normal terminal. The script asks for admin when it needs it.'
}
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw 'winget is missing. Update "App Installer" in the Microsoft Store, then try again.'
}

function Read-List($File) {
    Get-Content "$PSScriptRoot\$File" | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch '^#' }
}

function Test-Installed($Id) {
    winget list --id $Id --exact --accept-source-agreements | Out-Null
    return $LASTEXITCODE -eq 0
}

# 1. Remove apps you don't want
$bloat = @(Read-List 'bloat.txt')
Write-Host "`nApps to remove, if present:`n  $($bloat -join "`n  ")"
$debloat = (Read-Host 'Remove these? (y/N)') -eq 'y'
if ($debloat) {
    foreach ($name in $bloat) {
        try {
            if ($name -like 'winget:*') {
                $id = $name.Substring(7)
                if (Test-Installed $id) {
                    winget uninstall --id $id --exact
                    if ($LASTEXITCODE -ne 0) { $failed += "remove $id" }
                }
            } else {
                Get-AppxPackage -Name $name | Remove-AppxPackage
            }
        } catch { $failed += "remove $name" }
    }
}

# 2. Install apps
foreach ($id in Read-List 'apps.txt') {
    if (Test-Installed $id) { Write-Host "already installed: $id"; continue }
    winget install --id $id --exact --source winget --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { $failed += "install $id" }
}

# 3. Kanata key remaps: start now and at every sign-in
try {
    $kanata = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\jtroo.kanata_gui_*" -Recurse -Filter 'kanata_windows_gui_*.exe' |
        Select-Object -First 1
    if (-not $kanata) { throw 'kanata not found' }
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut("$([Environment]::GetFolderPath('Startup'))\Kanata.lnk")
    $link.TargetPath = $kanata.FullName
    $link.Arguments = "--cfg `"$PSScriptRoot\kanata.kbd`""
    $link.Save()
    if (-not (Get-Process 'kanata*' -ErrorAction SilentlyContinue)) { Start-Process $link.FullName }
} catch { $failed += "kanata: $_" }

# 4. Firefox policies and system settings (asks for admin)
$adminArgs = "-NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\admin.ps1`" -User `"$env:USERDOMAIN\$env:USERNAME`""
if ($debloat) { $adminArgs += ' -Debloat' }
try {
    $process = Start-Process powershell.exe -Verb RunAs -ArgumentList $adminArgs -Wait -PassThru
    if ($process.ExitCode -ne 0) { $failed += 'admin steps' }
} catch { $failed += 'admin steps (prompt declined?)' }

# 5. Preferences
try { & "$PSScriptRoot\preferences.ps1" } catch { $failed += "preferences: $_" }

if ($failed) { Write-Warning "These did not finish:`n  $($failed -join "`n  ")" }
Write-Host "`nDone. Restart to apply everything."

# The steps that need admin rights. setup.ps1 starts this for you.
param([string]$User, [switch]$Debloat)
$ErrorActionPreference = 'Stop'

function Set-Reg($Path, $Name, $Value) {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType DWord -Force | Out-Null
}

try {
    # A different admin account would get the per-user setting below instead of you
    if ("$env:USERDOMAIN\$env:USERNAME" -ne $User) {
        throw "Approve the admin prompt as $User. That account must be an administrator."
    }

    # Firefox policies
    $firefox = "$env:ProgramFiles\Mozilla Firefox"
    if (Test-Path $firefox) {
        New-Item -ItemType Directory -Path "$firefox\distribution" -Force | Out-Null
        Copy-Item "$PSScriptRoot\firefox-policies.json" "$firefox\distribution\policies.json" -Force
    } else {
        Write-Warning 'Firefox not found, so its policies were skipped.'
    }

    # Windows policies
    $policies = 'SOFTWARE\Policies\Microsoft'
    Set-Reg "HKLM:\$policies\Dsh" 'AllowNewsAndInterests' 0                        # no Widgets
    Set-Reg "HKLM:\$policies\Windows\DataCollection" 'AllowTelemetry' 1            # required data only
    Set-Reg "HKLM:\$policies\Windows\WindowsAI" 'DisableAIDataAnalysis' 1          # no Recall snapshots
    Set-Reg "HKCU:\$policies\Windows\Explorer" 'DisableSearchBoxSuggestions' 1     # no web results in Start
    Set-Reg "HKLM:\$policies\Windows\DeliveryOptimization" 'DODownloadMode' 0     # don't upload updates to other PCs

    # Display: don't change brightness based on content (0 = off, 1 = always, 2 = on battery only)
    Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'CABCOption' 0

    # Edge: don't run in the background, skip the welcome screens
    Set-Reg "HKLM:\$policies\Edge" 'StartupBoostEnabled' 0
    Set-Reg "HKLM:\$policies\Edge" 'BackgroundModeEnabled' 0
    Set-Reg "HKLM:\$policies\Edge" 'HideFirstRunExperience' 1

    # Stop removed Store apps from being installed for new accounts
    if ($Debloat) {
        $names = Get-Content "$PSScriptRoot\bloat.txt" | ForEach-Object { $_.Trim() } |
            Where-Object { $_ -and $_ -notmatch '^(#|winget:)' }
        Get-AppxProvisionedPackage -Online | Where-Object { $names -contains $_.DisplayName } | ForEach-Object {
            try { $_ | Remove-AppxProvisionedPackage -Online | Out-Null }
            catch { Write-Warning "$($_.Exception.Message)" }
        }
    }
} catch {
    Write-Host "ERROR: $_" -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}

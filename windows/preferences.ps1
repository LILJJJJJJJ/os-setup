# Per-user preferences. No admin rights needed. Safe to run again.
$ErrorActionPreference = 'Stop'

function Set-Reg($Path, $Name, $Value, $Type = 'DWord') {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

$cv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion'
$advanced = "$cv\Explorer\Advanced"

# Appearance: light
Set-Reg "$cv\Themes\Personalize" 'AppsUseLightTheme' 1
Set-Reg "$cv\Themes\Personalize" 'SystemUsesLightTheme' 1

# Wallpaper: fill the screen
$wallpaper = Join-Path (Split-Path $PSScriptRoot -Parent) 'wallpapers\bliss.jpg'
Set-Reg 'HKCU:\Control Panel\Desktop' 'WallpaperStyle' '10' 'String'
Set-Reg 'HKCU:\Control Panel\Desktop' 'TileWallpaper' '0' 'String'
Add-Type -Namespace Setup -Name Desktop -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern bool SystemParametersInfo(uint action, uint param, string value, uint flags);
'@
# 20 = set wallpaper, 3 = save it and tell open programs
if (-not [Setup.Desktop]::SystemParametersInfo(20, 0, $wallpaper, 3)) {
    Write-Warning "Could not set the wallpaper: $wallpaper"
}

# Lock screen: same picture, instead of Windows Spotlight and its tips
$cdm = "$cv\ContentDeliveryManager"
foreach ($name in 'RotatingLockScreenEnabled', 'RotatingLockScreenOverlayEnabled', 'SubscribedContent-338387Enabled') {
    Set-Reg $cdm $name 0
}
try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime] | Out-Null
    [Windows.System.UserProfile.LockScreen, Windows.System.UserProfile, ContentType = WindowsRuntime] | Out-Null
    # PowerShell can't wait for these Windows calls directly, so turn them into .NET tasks
    $asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() |
        Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
    $forResult = $asTask | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' }
    $forAction = $asTask | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' }

    $open = [Windows.Storage.StorageFile]::GetFileFromPathAsync($wallpaper)
    $file = $forResult.MakeGenericMethod([Windows.Storage.StorageFile]).Invoke($null, @($open)).GetAwaiter().GetResult()
    $set = [Windows.System.UserProfile.LockScreen]::SetImageFileAsync($file)
    $forAction.Invoke($null, @($set)).GetAwaiter().GetResult() | Out-Null
} catch {
    Write-Warning "Could not set the lock screen picture: $_"
}

# Sound: no system sounds
Set-ItemProperty -Path 'HKCU:\AppEvents\Schemes' -Name '(default)' -Value '.None'
Get-Item 'HKCU:\AppEvents\Schemes\Apps\*\*\.Current' |
    ForEach-Object { Set-ItemProperty -LiteralPath $_.PSPath -Name '(default)' -Value '' }

# File Explorer: show file extensions and hidden files, open to This PC
Set-Reg $advanced 'HideFileExt' 0
Set-Reg $advanced 'Hidden' 1
Set-Reg $advanced 'LaunchTo' 1

# Taskbar: no search box or Task View button
Set-Reg "$cv\Search" 'SearchboxTaskbarMode' 0
Set-Reg $advanced 'ShowTaskViewButton' 0
# Right-click an app on the taskbar to end it
Set-Reg "$advanced\TaskbarDeveloperSettings" 'TaskbarEndTask' 1

# Keyboard: pressing Shift five times doesn't open Sticky Keys (gets in the way of games)
Set-Reg 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' 'String'

# Privacy: no app launch tracking, tailored ads or feedback requests
Set-Reg $advanced 'Start_TrackProgs' 0
Set-Reg "$cv\Privacy" 'TailoredExperiencesWithDiagnosticDataEnabled' 0
Set-Reg 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0

# Ads and suggestions: off
Set-Reg $advanced 'Start_IrisRecommendations' 0
Set-Reg $advanced 'ShowSyncProviderNotifications' 0
Set-Reg "$cv\AdvertisingInfo" 'Enabled' 0
Set-Reg "$cv\UserProfileEngagement" 'ScoobeSystemSettingEnabled' 0
foreach ($name in 'SilentInstalledAppsEnabled', 'SystemPaneSuggestionsEnabled', 'SoftLandingEnabled',
    'SubscribedContent-310093Enabled', 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled',
    'SubscribedContent-338393Enabled', 'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled') {
    Set-Reg $cdm $name 0
}

# Mouse: no acceleration
Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0' 'String'
Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '0' 'String'
Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '0' 'String'

# Right-click menu: always the full one, without "Show more options"
Set-Reg 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' '(default)' '' 'String'

# Optional: remove the # to put taskbar icons on the left
# Set-Reg $advanced 'TaskbarAl' 0

# Taskbar: always visible. Must come just before Explorer restarts, or Explorer overwrites it.
$rects = "$cv\Explorer\StuckRects3"
if (Test-Path $rects) {
    [byte[]]$settings = (Get-ItemProperty $rects).Settings
    $settings[8] = $settings[8] -band 0xFE   # the last bit is auto-hide
    Set-ItemProperty -Path $rects -Name 'Settings' -Value $settings
}
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue   # Windows starts it again

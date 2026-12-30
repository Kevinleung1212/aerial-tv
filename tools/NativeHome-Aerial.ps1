# Native HOME controller for Google TV / Aerial standard APK.
# Read-only by default. Do not use the guard APK; never disable SetupWraith.
param(
  [ValidateSet('Inspect','SetNativeHome','RestoreGoogleTV')] [string]$Mode = 'Inspect',
  [switch]$DisableLauncherX,
  [switch]$AllowWirelessAdb,
  [string]$Adb = 'adb'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$stock = 'com.google.android.apps.tv.launcherx'
$aerial = 'app.orchard.tv'
if (-not (Get-Command $Adb -ErrorAction SilentlyContinue)) { throw 'adb.exe not found.' }
$devices = @(& $Adb devices | Where-Object { $_ -match '^\S+\s+device\s*$' })
if ($devices.Count -ne 1) { throw 'Expected exactly one authorized ADB device. Run adb devices.' }
$serial = (($devices[0] -split '\s+')[0])
function Tv([string[]]$Arguments) {
  $output = @(& $Adb -s $serial shell @Arguments 2>&1)
  if ($LASTEXITCODE -ne 0) { throw ('ADB command failed: ' + ($Arguments -join ' ') + ': ' + ($output -join ' ')) }
  return ($output -join "`n").Trim()
}
function Status {
  Write-Host '== HOME Role ==' 
  Write-Host (Tv -Arguments @('dumpsys','role'))
  Write-Host '== HOME resolve: HOME + DEFAULT ==' 
  Write-Host (Tv -Arguments @('cmd','package','resolve-activity','--brief','--user','0','-a','android.intent.action.MAIN','-c','android.intent.category.HOME','-c','android.intent.category.DEFAULT'))
  Write-Host '== Disabled stock packages ==' 
  $disabled = Tv -Arguments @('pm','list','packages','-d','--user','0')
  $disabled -split "`n" | Where-Object { $_ -match 'launcherx|setupwraith' } | ForEach-Object { Write-Host $_ }
  Write-Host '== Accessibility, not modified ==' 
  Write-Host (Tv -Arguments @('settings','get','secure','enabled_accessibility_services'))
}
# Save current state before any changes. Backup contains device configuration: inspect before sharing.
$dest = Join-Path ([Environment]::GetFolderPath('Desktop')) ('Aerial-HOME-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.txt')
@('Device: ' + $serial, 'Mode: ' + $Mode, (Tv -Arguments @('dumpsys','role')), (Tv -Arguments @('dumpsys','package','preferred-activities')), (Tv -Arguments @('pm','list','packages','-d','--user','0'))) | Out-File -LiteralPath $dest -Encoding UTF8
Write-Host ('Backup: ' + $dest)
if ($Mode -eq 'Inspect') { Status; return }
if ($Mode -eq 'RestoreGoogleTV') {
  Write-Host (Tv -Arguments @('pm','enable','--user','0',$stock))
  try { Write-Host (Tv -Arguments @('cmd','role','add-role-holder','--user','0','android.app.role.HOME',$stock)) } catch { Write-Warning "Role assignment refused: $_" }
  try { Write-Host (Tv -Arguments @('cmd','package','set-home-activity','--user','0','com.google.android.apps.tv.launcherx/.home.HomeActivity')) } catch { Write-Warning "Preferred HOME assignment refused: $_" }
  Status
  return
}
if ($Mode -ne 'SetNativeHome') { throw 'Unsupported mode' }
if ($DisableLauncherX -and $serial.Contains(':') -and -not $AllowWirelessAdb) {
  throw 'Wireless ADB can disconnect. Use USB ADB or explicitly acknowledge risk with -AllowWirelessAdb only when you have a tested recovery method.'
}
if ((Tv -Arguments @('pm','path',$aerial)) -notmatch 'package:') { throw 'Aerial standard APK must be installed first.' }
$alreadyDisabled = (Tv -Arguments @('pm','list','packages','-d','--user','0')) -match '(?m)^package:com\.google\.android\.apps\.tv\.launcherx\s*$'
$changed = $false
try {
  try { Write-Host (Tv -Arguments @('cmd','role','add-role-holder','--user','0','android.app.role.HOME',$aerial)) } catch { Write-Warning "Role assignment refused: $_" }
  try { Write-Host (Tv -Arguments @('cmd','package','set-home-activity','--user','0','app.orchard.tv/.MainActivity')) } catch { Write-Warning "Preferred HOME assignment refused: $_" }
  if ($DisableLauncherX -and -not $alreadyDisabled) {
    Write-Host 'Disabling LauncherX only; SetupWraith remains enabled.'
    Write-Host (Tv -Arguments @('pm','disable-user','--user','0',$stock))
    $changed = $true
  }
  $resolved = Tv -Arguments @('cmd','package','resolve-activity','--brief','--user','0','-a','android.intent.action.MAIN','-c','android.intent.category.HOME','-c','android.intent.category.DEFAULT')
  Write-Host "HOME resolve:`n$resolved"
  if ($resolved -notmatch 'app\.orchard\.tv') { throw 'HOME did not resolve to Aerial. This TV may choose SetupWraith or vendor fallback.' }
  $changed = $false
  Write-Host 'Resolver points to Aerial. Physical remote HOME, cold boot and standby/wake MUST still be tested.'
} catch {
  if ($changed) {
    Write-Warning 'Home verification failed: attempting to restore Google TV LauncherX.'
    try { Write-Host (Tv -Arguments @('pm','enable','--user','0',$stock)) } catch { Write-Warning 'Automatic rollback failed: use verified local ADB recovery.' }
  }
  throw
}

# Rimette il driver originale di Windows sul canale comandi del PSVR (interfaccia 5).
# Toglie solo quel dispositivo: Windows lo ritrova e gli riassegna il driver standard.
# Restores the original Windows driver on the PSVR command channel (interface 5).
$it = (Get-UICulture).Name -like 'it*'
function T($i, $e) { if ($it) { $i } else { $e } }
$me = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
  return
}
$dev = @(Get-PnpDevice | Where-Object { $_.InstanceId -match '^USB\\VID_054C&PID_09AF&MI_05\\' })
if (-not $dev.Count) { Write-Host (T 'Canale comandi del PSVR non trovato.' 'PSVR command channel not found.') }
foreach ($d in $dev) { & pnputil.exe /remove-device "$($d.InstanceId)" }
& pnputil.exe /scan-devices
Start-Sleep 4
Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -match '^USB\\VID_054C&PID_09AF&MI_05\\' } | ForEach-Object {
  Write-Host ((T 'Driver attuale: ' 'Current driver: ') + (Get-PnpDeviceProperty -InstanceId $_.InstanceId -KeyName DEVPKEY_Device_Service).Data + (T ' (originale: HidUsb)' ' (original: HidUsb)'))
}
Read-Host (T 'Premi Invio per chiudere' 'Press Enter to close')

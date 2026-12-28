# Rimette il driver originale di Windows sul canale comandi del PSVR (interfaccia 5).
# Toglie solo quel dispositivo: Windows lo ritrova e gli riassegna il driver standard.
$me = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
  return
}
$dev = @(Get-PnpDevice | Where-Object { $_.InstanceId -match '^USB\\VID_054C&PID_09AF&MI_05\\' })
if (-not $dev.Count) { Write-Host 'Canale comandi del PSVR non trovato.' }
foreach ($d in $dev) { & pnputil.exe /remove-device "$($d.InstanceId)" }
& pnputil.exe /scan-devices
Start-Sleep 4
Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -match '^USB\\VID_054C&PID_09AF&MI_05\\' } | ForEach-Object {
  Write-Host ('Driver attuale: ' + (Get-PnpDeviceProperty -InstanceId $_.InstanceId -KeyName DEVPKEY_Device_Service).Data + ' (originale: HidUsb)')
}
Read-Host 'Premi Invio per chiudere'

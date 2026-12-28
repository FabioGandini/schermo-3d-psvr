# Crea sul desktop l'icona "Schermo 3D PSVR", che avvia avvia.ps1 da questa cartella.
param([string]$Dove = [Environment]::GetFolderPath('Desktop'))
$w = New-Object -ComObject WScript.Shell
$s = $w.CreateShortcut((Join-Path $Dove 'Schermo 3D PSVR.lnk'))
$s.TargetPath = "$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe"
$s.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSScriptRoot\avvia.ps1`""
$s.WorkingDirectory = $PSScriptRoot
$s.IconLocation = "$env:windir\System32\imageres.dll,103"
$s.WindowStyle = 7
$s.Save()
if ((Get-UICulture).Name -like 'it*') { Write-Host "Icona creata in $Dove" } else { Write-Host "Icon created in $Dove" }

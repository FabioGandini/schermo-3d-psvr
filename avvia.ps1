# Avvia "Schermo 3D PSVR": apre la pagina in Chrome e passa al visore i comandi
# accendi / 3D attivo / 3D spento. Ascolta solo su questo PC e si chiude da solo.
param([switch]$SoloComandi, [string]$Prova, [int]$Porta = 47853,
  [string]$Impostazioni = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Schermo 3D PSVR'))
$ErrorActionPreference = 'Stop'
$port = $Porta
$base = "http://localhost:$port/"
$log = Join-Path $PSScriptRoot 'avvio-log.txt'
function Log($m) { try { Add-Content -Path $log -Value "$(Get-Date -Format HH:mm:ss) $m" -Encoding UTF8 } catch {} }

Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public static class Psvr {
  static readonly Guid G = new Guid("5f2f3c1e-7a0b-4b52-9d0f-3d5c9b1e0a55");
  [StructLayout(LayoutKind.Sequential)] struct Ifd { public int cb; public Guid g; public int f; public IntPtr r; }
  [StructLayout(LayoutKind.Sequential)] struct Pipe { public int type; public byte id; public ushort max; public byte interval; }
  [DllImport("setupapi.dll",CharSet=CharSet.Unicode)] static extern IntPtr SetupDiGetClassDevsW(ref Guid g, IntPtr e, IntPtr w, int f);
  [DllImport("setupapi.dll")] static extern bool SetupDiEnumDeviceInterfaces(IntPtr s, IntPtr d, ref Guid g, int i, ref Ifd o);
  [DllImport("setupapi.dll",CharSet=CharSet.Unicode)] static extern bool SetupDiGetDeviceInterfaceDetailW(IntPtr s, ref Ifd i, IntPtr b, int n, out int req, IntPtr d);
  [DllImport("setupapi.dll")] static extern bool SetupDiDestroyDeviceInfoList(IntPtr s);
  [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern SafeFileHandle CreateFileW(string n, uint a, uint s, IntPtr p, uint c, uint f, IntPtr t);
  [DllImport("winusb.dll",SetLastError=true)] static extern bool WinUsb_Initialize(SafeFileHandle h, out IntPtr w);
  [DllImport("winusb.dll")] static extern bool WinUsb_Free(IntPtr w);
  [DllImport("winusb.dll",SetLastError=true)] static extern bool WinUsb_QueryPipe(IntPtr w, byte alt, byte i, out Pipe p);
  [DllImport("winusb.dll",SetLastError=true)] static extern bool WinUsb_SetPipePolicy(IntPtr w, byte id, uint t, uint n, ref uint v);
  [DllImport("winusb.dll",SetLastError=true)] static extern bool WinUsb_WritePipe(IntPtr w, byte id, byte[] b, int n, out int done, IntPtr o);
  [DllImport("winusb.dll",SetLastError=true)] static extern bool WinUsb_ReadPipe(IntPtr w, byte id, byte[] b, int n, out int done, IntPtr o);
  static SafeFileHandle file; static IntPtr usb = IntPtr.Zero; static byte pin, pout;

  static string Path() {
    Guid g = G; IntPtr s = SetupDiGetClassDevsW(ref g, IntPtr.Zero, IntPtr.Zero, 0x12); string r = null;
    var d = new Ifd(); d.cb = Marshal.SizeOf(typeof(Ifd));
    if (SetupDiEnumDeviceInterfaces(s, IntPtr.Zero, ref g, 0, ref d)) {
      int n; SetupDiGetDeviceInterfaceDetailW(s, ref d, IntPtr.Zero, 0, out n, IntPtr.Zero);
      IntPtr b = Marshal.AllocHGlobal(n); Marshal.WriteInt32(b, 8);
      if (SetupDiGetDeviceInterfaceDetailW(s, ref d, b, n, out n, IntPtr.Zero)) r = Marshal.PtrToStringUni(b + 4);
      Marshal.FreeHGlobal(b);
    }
    SetupDiDestroyDeviceInfoList(s); return r;
  }
  public static bool Ready() { return Path() != null; }
  public static void Close() { if (usb != IntPtr.Zero) WinUsb_Free(usb); usb = IntPtr.Zero; if (file != null) file.Close(); file = null; }
  static void Open() {
    if (usb != IntPtr.Zero) return;
    string p = Path(); if (p == null) throw new Exception("canale comandi non presente: visore spento o driver non attivo / command channel not found: headset off or driver not active");
    file = CreateFileW(p, 0xC0000000, 3, IntPtr.Zero, 3, 0x40000080, IntPtr.Zero);
    if (file.IsInvalid) { int e = Marshal.GetLastWin32Error(); file = null; throw new Exception("canale occupato / channel busy, error " + e); }
    if (!WinUsb_Initialize(file, out usb)) { int e = Marshal.GetLastWin32Error(); usb = IntPtr.Zero; Close(); throw new Exception("WinUSB non pronto / not ready, error " + e); }
    pin = pout = 0; Pipe q;
    for (byte i = 0; WinUsb_QueryPipe(usb, 0, i, out q); i++) if ((q.id & 0x80) != 0) pin = q.id; else pout = q.id;
    if (pout == 0) { Close(); throw new Exception("uscita comandi non trovata / command output not found"); }
    uint t = 1000; WinUsb_SetPipePolicy(usb, pout, 3, 4, ref t);
    if (pin != 0) { t = 60; WinUsb_SetPipePolicy(usb, pin, 3, 4, ref t); }
  }
  static string Drain() {
    string s = ""; if (pin == 0) return s; var b = new byte[64]; int n;
    for (int i = 0; i < 6 && WinUsb_ReadPipe(usb, pin, b, 64, out n, IntPtr.Zero); i++) s += " <" + BitConverter.ToString(b, 0, Math.Min(n, 12)) + ">";
    return s;
  }
  static string Once(byte[] c) {
    Open(); Drain(); int n;
    if (!WinUsb_WritePipe(usb, pout, c, c.Length, out n, IntPtr.Zero)) throw new Exception("comando rifiutato / command rejected, error " + Marshal.GetLastWin32Error());
    return "sent " + n + " bytes to 0x" + pout.ToString("x") + ", reply:" + Drain();
  }
  public static string Send(byte id, byte on) {
    var c = new byte[] { id, 0, 0xaa, 4, on, 0, 0, 0 };
    try { return Once(c); } catch (Exception) { Close(); return Once(c); }   // un secondo tentativo dopo riaccensione
  }
}
'@

# Impostazioni della pagina, in un file nei Documenti dell'utente
$setFile = Join-Path $Impostazioni 'impostazioni.json'
function Read-Settings {
  if (-not (Test-Path -LiteralPath $setFile)) { return @{ trovate = $false } }
  try { return @{ trovate = $true; valori = ([IO.File]::ReadAllText($setFile) | ConvertFrom-Json) } }
  catch { Log "impostazioni illeggibili: $($_.Exception.Message)"; return @{ trovate = $false } }
}
function Save-Settings($text) {
  if ($text.Length -gt 4000) { throw 'impostazioni troppo lunghe' }
  $in = $text | ConvertFrom-Json
  $out = [ordered]@{}
  if ($in.lingua -in 'it', 'en') { $out.lingua = $in.lingua }
  if ($in.formato -in 'sbs', 'ou', 'mono', 'sbs180', 'ou360') { $out.formato = $in.formato }
  foreach ($n in @('vicinanza', 30, 150), @('profondita', -50, 50), @('altezza', 50, 220)) {
    $v = $in.($n[0]); if ($null -ne $v) { $out[$n[0]] = [Math]::Max($n[1], [Math]::Min($n[2], [int]$v)) }
  }
  foreach ($n in 'scambia', 'fisso') { $out[$n] = $in.$n -eq $true }
  New-Item -ItemType Directory -Force (Split-Path $setFile) | Out-Null
  [IO.File]::WriteAllText($setFile, ($out | ConvertTo-Json))
}

# Driver del canale comandi: spento | manca | installazione | riaccendi | ok
$guid = '{5f2f3c1e-7a0b-4b52-9d0f-3d5c9b1e0a55}'
$script:setup = $null
function Driver-State {
  if ($script:setup -and -not $script:setup.HasExited) { return @{ ok = $true; stato = 'installazione' } }
  $dev = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match '^USB\\VID_054C&PID_09AF&MI_05\\' })
  if (-not $dev.Count) { return @{ ok = $true; stato = 'spento' } }
  $id = $dev[0].InstanceId
  $svc = (Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_Service -ErrorAction SilentlyContinue).Data
  $ids = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Enum\$id\Device Parameters" -ErrorAction SilentlyContinue).DeviceInterfaceGUIDs
  if ($svc -ne 'WinUSB' -or $ids -notcontains $guid) {
    $why = ''
    if ($script:setup) { $why = [string](Get-Content (Join-Path $PSScriptRoot 'driver-log.txt') -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^(ERRORE|ERROR): ' } | Select-Object -Last 1) }
    return @{ ok = $true; stato = 'manca'; errore = $why }
  }
  if ([Psvr]::Ready()) { return @{ ok = $true; stato = 'ok' } }
  return @{ ok = $true; stato = 'riaccendi' }
}
function Install-Driver {
  if ($script:setup -and -not $script:setup.HasExited) { return @{ ok = $true } }
  [Psvr]::Close()
  $file = Join-Path $PSScriptRoot 'installa-driver.ps1'
  try { $script:setup = Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -PassThru -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$file`""; Log 'installazione driver avviata'; return @{ ok = $true } }
  catch { Log "installazione driver non avviata: $($_.Exception.Message)"; return @{ ok = $false; info = 'annullata' } }
}

function Command($name) {
  switch ($name) {
    'accendi' { [Psvr]::Send(0x17, 1) }
    'vr/on'   { [Psvr]::Send(0x17, 1) + ' | ' + [Psvr]::Send(0x23, 1) }
    'vr/off'  { [Psvr]::Send(0x23, 0) }
    default   { throw 'comando sconosciuto' }
  }
}
if ($Prova) { try { Command $Prova } finally { [Psvr]::Close() }; return }

function Open-Page {
  if ($SoloComandi) { return }
  $chrome = "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe" | Where-Object { Test-Path $_ } | Select-Object -First 1
  if ($chrome) { Start-Process $chrome "--app=$base" } else { Start-Process $base }
}

$server = New-Object System.Net.HttpListener
$server.Prefixes.Add($base)
try { $server.Start() } catch { Open-Page; return }   # gia' avviato: riapri solo la pagina
Set-Content -Path $log -Value "avvio $(Get-Date -Format s)" -Encoding UTF8
Open-Page
$last = Get-Date
$pending = $server.GetContextAsync()
try {
  while (((Get-Date) - $last).TotalSeconds -lt 180) {
    if (-not $pending.Wait(1000)) { continue }
    $ctx = $pending.Result; $pending = $server.GetContextAsync()
    $code = 200; $type = 'application/json; charset=utf-8'; $body = [byte[]]@()
    try {
      $path = $ctx.Request.Url.AbsolutePath.Trim('/')
      if ($ctx.Request.HttpMethod -eq 'GET' -and $path -eq '') {
        $type = 'text/html; charset=utf-8'; $body = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'schermo-3d-psvr.html')); $last = Get-Date
      } elseif ($ctx.Request.HttpMethod -eq 'GET' -and $path -eq 'impostazioni' -and $ctx.Request.Headers['X-PSVR'] -eq '1') {
        $body = [Text.Encoding]::UTF8.GetBytes((Read-Settings | ConvertTo-Json -Compress -Depth 4))
      } elseif ($ctx.Request.HttpMethod -eq 'POST' -and $ctx.Request.Headers['X-PSVR'] -eq '1') {
        $last = Get-Date
        if ($path -eq 'ping') { $r = @{ ok = $true } }
        elseif ($path -eq 'driver') { $r = Driver-State }
        elseif ($path -eq 'driver/installa') { $r = Install-Driver; $last = Get-Date }
        elseif ($path -eq 'impostazioni') {
          try { Save-Settings (New-Object IO.StreamReader($ctx.Request.InputStream, [Text.Encoding]::UTF8)).ReadToEnd(); $r = @{ ok = $true } }
          catch { Log "impostazioni ERRORE $($_.Exception.Message)"; $r = @{ ok = $false; info = $_.Exception.Message } }
        }
        else { try { $m = Command $path; Log "$path $m"; $r = @{ ok = $true; info = $m } } catch { $m = $_.Exception.InnerException; if (-not $m) { $m = $_.Exception }; Log "$path ERRORE $($m.Message)"; $r = @{ ok = $false; info = $m.Message } } }
        $body = [Text.Encoding]::UTF8.GetBytes(($r | ConvertTo-Json -Compress))
      } else { $code = 404 }
      $ctx.Response.StatusCode = $code; $ctx.Response.ContentType = $type; $ctx.Response.Headers['Cache-Control'] = 'no-store'
      $ctx.Response.ContentLength64 = $body.Length; $ctx.Response.OutputStream.Write($body, 0, $body.Length)
    } catch { Log "richiesta: $($_.Exception.Message)" } finally { try { $ctx.Response.Close() } catch {} }
  }
} finally { [Psvr]::Close(); $server.Stop(); Log 'chiuso' }

# Assegna il driver WinUSB (incluso in Windows) SOLO al canale comandi del PSVR:
# USB VID_054C PID_09AF interfaccia 5. Va eseguito come amministratore a visore acceso.
# Per tornare indietro: ripristina-driver.ps1
# Assigns the WinUSB driver built into Windows ONLY to the PSVR command channel (run as administrator).
$ErrorActionPreference = 'Stop'
$it = (Get-UICulture).Name -like 'it*'
function T($i, $e) { if ($it) { $i } else { $e } }
$log = Join-Path $PSScriptRoot 'driver-log.txt'
function Say($m) { Write-Host $m; Add-Content -Path $log -Value $m -Encoding UTF8 }
Set-Content -Path $log -Value "installazione $(Get-Date -Format s)" -Encoding UTF8
$guid = '{5f2f3c1e-7a0b-4b52-9d0f-3d5c9b1e0a55}'   # identificatore usato da avvia.ps1

$code = @'
using System; using System.Runtime.InteropServices; using System.Text; using System.ComponentModel;
public static class ForceDriver {
  [StructLayout(LayoutKind.Sequential)] public struct DevInfo { public int cb; public Guid cls; public int inst; public IntPtr r; }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct DrvInfo { public int cb; public int type; public IntPtr r;
    [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string desc; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string mfg; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string prov; public long date; public long ver; }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct InstParams { public int cb; public int flags; public int flagsEx; public IntPtr hwnd, h, ctx, queue, cls; public int r;
    [MarshalAs(UnmanagedType.ByValTStr,SizeConst=260)] public string path; }
  const string S = "setupapi.dll";
  [DllImport(S,SetLastError=true)] static extern IntPtr SetupDiCreateDeviceInfoList(IntPtr g, IntPtr w);
  [DllImport(S,SetLastError=true)] static extern bool SetupDiDestroyDeviceInfoList(IntPtr s);
  [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiOpenDeviceInfoW(IntPtr s, string id, IntPtr w, int f, ref DevInfo d);
  [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiSetDeviceRegistryPropertyW(IntPtr s, ref DevInfo d, int p, byte[] b, int n);
  [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiGetDeviceInstallParamsW(IntPtr s, ref DevInfo d, ref InstParams p);
  [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiSetDeviceInstallParamsW(IntPtr s, ref DevInfo d, ref InstParams p);
  [DllImport(S,SetLastError=true)] static extern bool SetupDiBuildDriverInfoList(IntPtr s, ref DevInfo d, int t);
  [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiEnumDriverInfoW(IntPtr s, ref DevInfo d, int t, int i, ref DrvInfo o);
  [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiGetDriverInfoDetailW(IntPtr s, ref DevInfo d, ref DrvInfo o, IntPtr b, int n, out int req);
  [DllImport("newdev.dll",SetLastError=true)] static extern bool DiInstallDevice(IntPtr w, IntPtr s, ref DevInfo d, ref DrvInfo o, int f, out bool reboot);
  static void Ck(bool ok, string w) { if (!ok) { int e = Marshal.GetLastWin32Error(); throw new Exception(w + ": errore 0x" + e.ToString("x") + " " + new Win32Exception(e).Message); } }
  public static string Install(string id, string inf, Guid cls, string hwid) {
    if (IntPtr.Size != 8) throw new Exception("serve PowerShell a 64 bit");
    IntPtr s = SetupDiCreateDeviceInfoList(IntPtr.Zero, IntPtr.Zero);
    try {
      var d = new DevInfo(); d.cb = Marshal.SizeOf(typeof(DevInfo));
      Ck(SetupDiOpenDeviceInfoW(s, id, IntPtr.Zero, 0, ref d), "apertura dispositivo");
      byte[] g = Encoding.Unicode.GetBytes(cls.ToString("B") + "\0");
      Ck(SetupDiSetDeviceRegistryPropertyW(s, ref d, 8, g, g.Length), "cambio classe");
      var p = new InstParams(); p.cb = Marshal.SizeOf(typeof(InstParams));
      Ck(SetupDiGetDeviceInstallParamsW(s, ref d, ref p), "lettura parametri");
      p.flags |= 0x10000; p.flagsEx |= 0x800; p.path = inf;   // solo questo INF, elenco completo
      Ck(SetupDiSetDeviceInstallParamsW(s, ref d, ref p), "scrittura parametri");
      Ck(SetupDiBuildDriverInfoList(s, ref d, 1), "elenco driver");
      for (int i = 0; ; i++) {
        var o = new DrvInfo(); o.cb = Marshal.SizeOf(typeof(DrvInfo));
        if (!SetupDiEnumDriverInfoW(s, ref d, 1, i, ref o)) throw new Exception("driver WinUSB non trovato nell'elenco (" + i + " voci)");
        int req; IntPtr b = Marshal.AllocHGlobal(8192); string hw = "";
        try { for (int k = 0; k < 8192; k += 8) Marshal.WriteInt64(b, k, 0); Marshal.WriteInt32(b, 1584);
          if (SetupDiGetDriverInfoDetailW(s, ref d, ref o, b, 8192, out req)) hw = Marshal.PtrToStringUni(b + 1576); } finally { Marshal.FreeHGlobal(b); }
        if (!string.Equals(hw, hwid, StringComparison.OrdinalIgnoreCase)) continue;
        bool reboot; Ck(DiInstallDevice(IntPtr.Zero, s, ref d, ref o, 0, out reboot), "installazione");
        return o.desc + (reboot ? " (serve un riavvio)" : "");
      }
    } finally { SetupDiDestroyDeviceInfoList(s); }
  }
}
'@

try {
  $me = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
  if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw (T 'servono i diritti di amministratore' 'administrator rights are required') }
  $dev = @(Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -match '^USB\\VID_054C&PID_09AF&MI_05\\' })
  if ($dev.Count -ne 1) { throw (T "canale comandi del PSVR non trovato (trovati: $($dev.Count)). Accendi il visore e riprova." "PSVR command channel not found (found: $($dev.Count)). Turn on the headset and try again.") }
  $id = $dev[0].InstanceId
  Say ((T 'dispositivo: ' 'device: ') + $id)
  $svc = (Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_Service).Data
  Say ((T 'driver prima: ' 'driver before: ') + $svc)
  if ($svc -ne 'WinUSB') {
    Add-Type -TypeDefinition $code
    Say ((T 'installato: ' 'installed: ') + [ForceDriver]::Install($id, "$env:windir\INF\winusb.inf", [Guid]'88BAE032-5A81-49f0-BC3D-A4FF138216D6', 'USB\MS_COMP_WINUSB'))
  }
  $key = "HKLM:\SYSTEM\CurrentControlSet\Enum\$id\Device Parameters"
  New-ItemProperty -Path $key -Name DeviceInterfaceGUIDs -PropertyType MultiString -Value @($guid) -Force | Out-Null
  Say (T 'identificatore registrato' 'identifier registered')
  Say ((& pnputil.exe /restart-device "$id" | Out-String).Trim())
  Start-Sleep 2
  Say ((T 'driver dopo: ' 'driver after: ') + (Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_Service).Data + (T ', stato ' ', status ') + (Get-PnpDevice -InstanceId $id).Status)
  Say (T 'FATTO. Ora spegni e riaccendi il visore.' 'DONE. Now turn the headset off and on again.')
} catch {
  Say ((T 'ERRORE: ' 'ERROR: ') + $_.Exception.Message)
  Say (T 'Per rimettere tutto come prima esegui ripristina-driver.ps1' 'To undo everything run ripristina-driver.ps1')
  exit 1
}

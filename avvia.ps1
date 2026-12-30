# Avvia "Schermo 3D PSVR": apre la pagina in Chrome e passa al visore i comandi
# accendi / 3D attivo / 3D spento. Ascolta solo su questo PC e si chiude da solo
# circa 3 minuti dopo aver chiuso la pagina e spento il visore.
param([switch]$SoloComandi, [string]$Prova, [int]$Porta = 47853,
  [string]$Impostazioni = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Schermo 3D PSVR'))
$ErrorActionPreference = 'Stop'
$port = $Porta
$base = "http://localhost:$port/"
$log = Join-Path $PSScriptRoot 'avvio-log.txt'
function Log($m) { try { Add-Content -Path $log -Value "$(Get-Date -Format HH:mm:ss) $m" -Encoding UTF8 } catch {} }

Add-Type -TypeDefinition @'
using System; using System.IO; using System.Threading; using System.Collections.Concurrent; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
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

  static string Path() { return Find(G, null); }
  static string Find(Guid g, string part) {
    IntPtr s = SetupDiGetClassDevsW(ref g, IntPtr.Zero, IntPtr.Zero, 0x12); string r = null;
    var d = new Ifd(); d.cb = Marshal.SizeOf(typeof(Ifd));
    for (int k = 0; r == null && SetupDiEnumDeviceInterfaces(s, IntPtr.Zero, ref g, k, ref d); k++) {
      int n; SetupDiGetDeviceInterfaceDetailW(s, ref d, IntPtr.Zero, 0, out n, IntPtr.Zero);
      IntPtr b = Marshal.AllocHGlobal(n); Marshal.WriteInt32(b, 8);
      if (SetupDiGetDeviceInterfaceDetailW(s, ref d, b, n, out n, IntPtr.Zero)) r = Marshal.PtrToStringUni(b + 4);
      Marshal.FreeHGlobal(b);
      if (part != null && r != null && r.IndexOf(part, StringComparison.OrdinalIgnoreCase) < 0) r = null;
    }
    SetupDiDestroyDeviceInfoList(s); return r;
  }
  public static bool Ready() { return Path() != null; }
  static readonly object gate = new object();
  public static void Close() { lock (gate) { Shut(); } }
  static void Shut() { if (usb != IntPtr.Zero) WinUsb_Free(usb); usb = IntPtr.Zero; if (file != null) file.Close(); file = null; }
  static void Open() {
    if (usb != IntPtr.Zero) return;
    string p = Path(); if (p == null) throw new Exception("canale comandi non presente: visore spento o driver non attivo / command channel not found: headset off or driver not active");
    file = CreateFileW(p, 0xC0000000, 3, IntPtr.Zero, 3, 0x40000080, IntPtr.Zero);
    if (file.IsInvalid) { int e = Marshal.GetLastWin32Error(); file = null; throw new Exception("canale occupato / channel busy, error " + e); }
    if (!WinUsb_Initialize(file, out usb)) { int e = Marshal.GetLastWin32Error(); usb = IntPtr.Zero; Shut(); throw new Exception("WinUSB non pronto / not ready, error " + e); }
    pin = pout = 0; Pipe q;
    for (byte i = 0; WinUsb_QueryPipe(usb, 0, i, out q); i++) if ((q.id & 0x80) != 0) pin = q.id; else pout = q.id;
    if (pout == 0) { Shut(); throw new Exception("uscita comandi non trovata / command output not found"); }
    uint t = 1000; WinUsb_SetPipePolicy(usb, pout, 3, 4, ref t);
    if (pin != 0) { t = 60; WinUsb_SetPipePolicy(usb, pin, 3, 4, ref t); }
  }
  static string Drain() {
    string s = ""; if (pin == 0) return s; var b = new byte[64]; int n;
    for (int i = 0; i < 6 && WinUsb_ReadPipe(usb, pin, b, 64, out n, IntPtr.Zero); i++) s += " <" + BitConverter.ToString(b, 0, Math.Min(n, 12)) + ">";
    return s;
  }
  static string Once(byte[] c) {
    Open(); string before = Drain(); int n;
    if (!WinUsb_WritePipe(usb, pout, c, c.Length, out n, IntPtr.Zero)) throw new Exception("comando rifiutato / command rejected, error " + Marshal.GetLastWin32Error());
    return "sent " + n + " bytes to 0x" + pout.ToString("x") + ", reply:" + Drain() + (before == "" ? "" : ", before:" + before);
  }
  public static string Send(byte id, byte on) {
    if (id == 0x23) { Vr = on == 1; if (Vr) SetLook(false); }
    string r = Try(new byte[] { id, 0, 0xaa, 4, on, 0, 0, 0 });
    if (id == 0x17 && on == 1) lock (gate) { due = DateTime.Now.AddSeconds(5); }   // a visore acceso rimette la dimensione salvata
    return r;
  }
  static string Try(byte[] c) { lock (gate) { try { return Once(c); } catch (Exception) { Shut(); return Once(c); } } }   // un secondo tentativo dopo riaccensione

  // Pulsanti sul cavo, quando il visore fa da schermo normale: muto ricentra, + e - avvicinano e allontanano.
  // Nei film 3D ci pensa la pagina. Ogni cambio di dimensione fa anche ricentrare lo schermo.
  public static volatile bool Vr, Connected;
  public static readonly ConcurrentQueue<string> Messages = new ConcurrentQueue<string>();
  const int Min = 26, Max = 80, Step = 4;
  static volatile int size = 69; static volatile bool apply, center; static bool nudge; static string store, sensStore;
  public static void StartButtons(string sizeFile) {
    store = sizeFile; sensStore = System.IO.Path.Combine(System.IO.Path.GetDirectoryName(sizeFile), "sensibilita-testa.txt"); int v;
    try { if (File.Exists(sensStore) && int.TryParse(File.ReadAllText(sensStore).Trim(), out v)) sens = Math.Max(SensMin, Math.Min(SensMax, v)); } catch (IOException) {}
    try { if (File.Exists(store) && int.TryParse(File.ReadAllText(store).Trim(), out v)) { size = Math.Max(Min, Math.Min(Max, v)); } } catch (IOException) {}
    foreach (ThreadStart f in new ThreadStart[] { Listen, Work }) { var t = new Thread(f); t.IsBackground = true; t.Start(); }
  }
  // Visuale con la testa nei giochi: il movimento del visore diventa movimento del mouse.
  // Parte sempre spenta; agisce solo se davanti c'e' una finestra a schermo intero.
  [StructLayout(LayoutKind.Sequential)] struct Mi { public int dx, dy; public uint data, flags, time; public IntPtr extra; }
  [StructLayout(LayoutKind.Sequential)] struct In { public int type; public Mi mi; }
  [StructLayout(LayoutKind.Sequential)] struct Rc { public int l, t, r, b; }
  [StructLayout(LayoutKind.Sequential)] struct Mo { public int cb; public Rc all, work; public uint flags; }
  [DllImport("user32.dll",SetLastError=true)] static extern uint SendInput(uint n, In[] i, int cb);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr w, out Rc r);
  [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr w, uint f);
  [DllImport("user32.dll")] static extern bool GetMonitorInfoW(IntPtr m, ref Mo i);
  [DllImport("user32.dll")] static extern int GetWindowLongW(IntPtr w, int i);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassNameW(IntPtr w, System.Text.StringBuilder s, int n);
  public const int SensMin = 5, SensMax = 100;   // punti del mouse per ogni grado
  static volatile bool look; static volatile int sens = 25; static volatile bool beep, saveSens;
  public static bool Look { get { return look; } }
  public static int Sens { get { return sens; } set { sens = Math.Max(SensMin, Math.Min(SensMax, value)); saveSens = true; } }
  public static bool SetLook(bool on) {
    if (on && (Vr || !Connected)) return false;
    if (on == look) return true;
    look = on; beep = true; if (Connected) apply = true;
    Messages.Enqueue("visuale con la testa " + (on ? "accesa, sensibilita' " + sens : "spenta")); return true;
  }
  [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr w);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr w, out uint p);
  static string front = "";
  public static string Front() {   // programma davanti, solo per il registro
    uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p);
    try { using (var x = System.Diagnostics.Process.GetProcessById((int)p)) return x.ProcessName; } catch (Exception) { return "?"; }
  }
  public static bool FullScreen() {
    IntPtr w = GetForegroundWindow(); if (w == IntPtr.Zero) return false;
    if (IsZoomed(w) && (GetWindowLongW(w, -16) & 0xC00000) == 0xC00000) return false;   // finestra normale ingrandita
    var c = new System.Text.StringBuilder(64); GetClassNameW(w, c, 64); string n = c.ToString();
    if (n == "Progman" || n == "WorkerW" || n == "Shell_TrayWnd") return false;
    Rc r; var m = new Mo(); m.cb = Marshal.SizeOf(typeof(Mo));
    if (!GetWindowRect(w, out r) || !GetMonitorInfoW(MonitorFromWindow(w, 2), ref m)) return false;
    return r.l <= m.all.l + 2 && r.t <= m.all.t + 2 && r.r >= m.all.r - 2 && r.b >= m.all.b - 2;
  }
  public static uint Move(int dx, int dy) { var i = new In[1]; i[0].mi.dx = dx; i[0].mi.dy = dy; i[0].mi.flags = 1; return SendInput(1, i, Marshal.SizeOf(typeof(In))); }
  static double[] up = { 0, 1, 0 }, drift = { 0, 0, 0 }; static double still; static int tick = -1;
  // Gradi di rotazione (destra, basso) contenuti in un pacchetto; b[0] e' il numero del report
  public static double[] Turn(byte[] b) {
    double right = 0, down = 0;
    for (int o = 17; o <= 33; o += 16) {
      int t = b[o] | b[o + 1] << 8 | b[o + 2] << 16, us = tick < 0 ? 500 : (t - tick) & 0xffffff; tick = t;
      if (us < 100 || us > 20000) us = 500;
      double dt = us * 1e-6; var v = new double[6];
      for (int i = 0; i < 6; i++) v[i] = BitConverter.ToInt16(b, o + 4 + i * 2);
      double[] g = { v[1] * 0.00105, v[0] * 0.00105, -v[2] * 0.00105 }, a = { v[4] / 16384, v[3] / 16384, -v[5] / 16384 };
      double an = Math.Sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]);
      still = Math.Sqrt(g[0] * g[0] + g[1] * g[1] + g[2] * g[2]) < 0.06 && Math.Abs(an - 1) < 0.06 ? still + dt : 0;
      for (int i = 0; i < 3; i++) { if (still > 0.7) drift[i] += (g[i] - drift[i]) * Math.Min(1, dt * 0.8); g[i] -= drift[i]; }
      // direzione "su" vista dalla testa: segue la rotazione e si corregge piano con la gravita'
      double ux = up[0] - (g[1] * up[2] - g[2] * up[1]) * dt, uy = up[1] - (g[2] * up[0] - g[0] * up[2]) * dt, uz = up[2] - (g[0] * up[1] - g[1] * up[0]) * dt;
      if (an > 0.8 && an < 1.2) { ux += (a[0] / an - ux) * dt * 2; uy += (a[1] / an - uy) * dt * 2; uz += (a[2] / an - uz) * dt * 2; }
      double un = Math.Sqrt(ux * ux + uy * uy + uz * uz); up[0] = ux / un; up[1] = uy / un; up[2] = uz / un;
      double speed = Math.Sqrt(g[0] * g[0] + g[1] * g[1] + g[2] * g[2]), k = Math.Min(1, speed / 0.03) * dt * 180 / Math.PI;   // attenua il tremolio
      double hn = Math.Sqrt(up[0] * up[0] + up[1] * up[1]);
      right -= (g[0] * up[0] + g[1] * up[1] + g[2] * up[2]) * k;
      if (hn > 0.2) down -= (g[0] * up[1] - g[1] * up[0]) / hn * k;
    }
    return new double[] { right, down };
  }
  static int last, since; static bool held;
  public static void Press(int now) {
    int down = now & ~last, released = last & ~now; last = now;
    if (Vr) { held = false; return; }
    int plus = (down & 2) != 0 ? 1 : (down & 4) != 0 ? -1 : 0;
    if (plus != 0 && look) { Sens = sens + plus * Math.Max(1, sens / 8); Messages.Enqueue("sensibilita' " + sens); }
    else if (plus != 0) { size = Math.Max(Min, Math.Min(Max, size + plus * Step)); apply = true; }
    // muto: tocco breve ricentra, tenuto premuto accende o spegne la visuale con la testa
    if ((down & 8) != 0) { held = true; since = Environment.TickCount; }
    if (held && Environment.TickCount - since > 900) { held = false; SetLook(!look); }
    if ((released & 8) != 0 && held) { held = false; center = true; }
  }
  // Riporta sul monitor la finestra della pagina gia' aperta (doppio clic sull'icona ad app avviata)
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc e, IntPtr l);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowTextW(IntPtr w, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr w);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr w);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr w, int c);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr w, IntPtr after, int x, int y, int cx, int cy, uint f);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr w);
  [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on);
  [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
  const string PageClass = "Chrome_WidgetWin_1";
  static IntPtr PageWindow() {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, l) => {
      if (!IsWindowVisible(h)) return true;
      var s = new System.Text.StringBuilder(256); GetClassNameW(h, s, 256); if (!s.ToString().StartsWith(PageClass)) return true;
      GetWindowTextW(h, s, 256); string n = s.ToString().Replace(" - Google Chrome", "");
      if (n != "Schermo 3D PSVR" && n != "PSVR 3D Screen") return true;
      found = h; return false;
    }, IntPtr.Zero);
    return found;
  }
  static bool Covers(IntPtr w, out Mo m) {   // occupa tutto uno schermo
    Rc r; m = new Mo(); m.cb = Marshal.SizeOf(typeof(Mo)); GetWindowRect(w, out r); GetMonitorInfoW(MonitorFromWindow(w, 2), ref m);
    return !IsZoomed(w) && r.l <= m.all.l && r.t <= m.all.t && r.r >= m.all.r && r.b >= m.all.b;
  }
  static void Activate(IntPtr w) {
    uint p, a = GetWindowThreadProcessId(GetForegroundWindow(), out p), me = GetCurrentThreadId();
    AttachThreadInput(me, a, true); SetForegroundWindow(w); AttachThreadInput(me, a, false);
  }
  public static bool ShowPage(int patience) {
    IntPtr w = PageWindow(); if (w == IntPtr.Zero) return false;
    if (IsIconic(w)) { ShowWindow(w, 9); Thread.Sleep(300); }
    Mo m; int end = Environment.TickCount + patience;
    while (Covers(w, out m)) { if (Environment.TickCount - end > 0) return false; Thread.Sleep(100); }   // la pagina sta uscendo dallo schermo intero
    Thread.Sleep(300); Covers(w, out m);
    if ((m.flags & 1) == 0) {   // non e' sullo schermo principale
      var main = new Mo(); main.cb = Marshal.SizeOf(typeof(Mo)); GetMonitorInfoW(MonitorFromWindow(IntPtr.Zero, 1), ref main);
      ShowWindow(w, 9);
      int cx = Math.Min(1000, main.work.r - main.work.l), cy = Math.Min(1100, main.work.b - main.work.t);
      SetWindowPos(w, IntPtr.Zero, main.work.l + (main.work.r - main.work.l - cx) / 2, main.work.t + (main.work.b - main.work.t - cy) / 2, cx, cy, 0x40);
    }
    Activate(w); return true;
  }
  static double restX, restY, degrees; static int nextCheck, nextSend, nextNote, sentCount, refused; static bool game;
  static void Head(byte[] b) {
    double[] d = Turn(b); int now = Environment.TickCount;
    if (!look || Vr) { restX = restY = degrees = 0; sentCount = refused = 0; front = ""; nextNote = now + 4000; return; }
    degrees += Math.Abs(d[0]) + Math.Abs(d[1]);
    if (now - nextCheck >= 0) {
      game = FullScreen(); nextCheck = now + 250;
      string f = Front() + (game ? ", schermo intero" : ", NON a schermo intero: il mouse non si muove");
      if (f != front) { front = f; Messages.Enqueue("davanti: " + f); }
    }
    if (now - nextNote >= 0) {
      nextNote = now + 4000;
      Messages.Enqueue("testa: " + degrees.ToString("0") + " gradi, inviati " + sentCount + " movimenti, rifiutati " + refused); degrees = 0; sentCount = refused = 0;
    }
    if (!game) { restX = restY = 0; return; }
    restX += d[0] * sens; restY += d[1] * sens;
    if (now - nextSend < 0) return;   // passi piu' grandi, al ritmo di un mouse normale
    int x = (int)restX, y = (int)restY;
    if (x != 0 || y != 0) { nextSend = now + 8; restX -= x; restY -= y; if (Move(x, y) == 1) sentCount++; else refused++; }
  }
  static void Listen() {
    var hid = new Guid("4d1e55b2-f16f-11cf-88cb-001111000030");
    while (true) {
      try {
        string p = Find(hid, "vid_054c&pid_09af&mi_04");
        if (p != null) {
          var h = CreateFileW(p, 0x80000000, 3, IntPtr.Zero, 3, 0x40000000, IntPtr.Zero);
          if (!h.IsInvalid) using (var fs = new FileStream(h, FileAccess.Read, 1, true)) {
            Vr = false; var b = new byte[65]; last = 0; held = false;
            while (true) {
              // a visore spento la scatoletta resta collegata ma non manda dati
              var read = fs.ReadAsync(b, 0, 65);
              if (!read.Wait(5000)) { if (Connected) Messages.Enqueue("visore spento"); Connected = false; last = 0; held = false; SetLook(false); }
              if (read.Result != 65) break;
              if (!Connected) { Connected = true; fresh = true; Messages.Enqueue("visore acceso"); }   // nessun comando qui: aspetta i pulsanti
              Head(b);
              Press(b[1]);
            }
          }
        }
      } catch (Exception) {}   // visore spento o scollegato: riprova
      Connected = false; SetLook(false); Thread.Sleep(2000);
    }
  }
  static DateTime due = DateTime.MaxValue;
  static volatile bool fresh;   // appena acceso il visore ignora le dimensioni finche' non riceve "schermo normale"
  static void Work() {
    while (true) {
      Thread.Sleep(50);
      lock (gate) { if (DateTime.Now >= due) { due = DateTime.MaxValue; if (!Vr) apply = true; } }
      if (saveSens) { saveSens = false; try { Directory.CreateDirectory(System.IO.Path.GetDirectoryName(sensStore)); File.WriteAllText(sensStore, sens.ToString()); } catch (IOException) {} }
      if (beep) { beep = false; if (look) { Console.Beep(700, 120); Console.Beep(1100, 160); } else { Console.Beep(1100, 120); Console.Beep(600, 160); } }
      if (Vr || !(apply || center)) continue;
      bool a = apply; apply = center = false; int s = size; bool locked = look;   // bloccato = lo schermo resta davanti agli occhi, libero = fermo nella stanza
      nudge = a ? false : !nudge;   // stessa dimensione piu' o meno 1: il visore ricentra
      int send = nudge ? (s >= Max ? s - 1 : s + 1) : s;
      try {
        if (fresh) { Messages.Enqueue("schermo normale " + Try(new byte[] { 0x23, 0, 0xaa, 4, 0, 0, 0, 0 })); fresh = false; Thread.Sleep(1000); if (Vr) continue; }
        string r = Try(new byte[] { 0x21, 0, 0xaa, 16, (byte)(locked ? 0x00 : 0xC0), (byte)send, 50, 0x14, 0, 0, 0, 0, 0, 0, 0x20, 0, 0, 0, 1, 0 });
        Messages.Enqueue((a ? "dimensione " : "ricentra, dimensione ") + send + (locked ? " bloccato " : " ") + r);
        if (a) { Directory.CreateDirectory(System.IO.Path.GetDirectoryName(store)); File.WriteAllText(store, size.ToString()); }
      } catch (Exception e) { Messages.Enqueue("pulsanti ERRORE " + e.Message); }
      Thread.Sleep(350);   // mai comandi troppo ravvicinati
    }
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
function Copy-Numbers($from, $to) {
  foreach ($n in @('vicinanza', 30, 150), @('profondita', -50, 50), @('altezza', 50, 220), @('nitidezza', 0, 100), @('occhi', 55, 71)) {
    $v = $from.($n[0]); if ($null -ne $v) { $to[$n[0]] = [Math]::Max($n[1], [Math]::Min($n[2], [int]$v)) }
  }
}
function Save-Settings($text) {
  if ($text.Length -gt 4000) { throw 'impostazioni troppo lunghe' }
  $in = $text | ConvertFrom-Json
  $out = [ordered]@{}
  if ($in.lingua -in 'it', 'en') { $out.lingua = $in.lingua }
  if ($in.formato -in 'sbs', 'ou', 'mono', 'sbs180', 'ou360') { $out.formato = $in.formato }
  Copy-Numbers $in $out
  foreach ($n in 'scambia', 'fisso') { $out[$n] = $in.$n -eq $true }
  foreach ($g in 'formati', 'file') {   # regolazioni per formato: abituali e dei file aperti dal PC
    $all = [ordered]@{}
    foreach ($f in 'sbs', 'ou', 'mono', 'sbs180', 'ou360') {
      $one = $in.$g.$f; if ($null -eq $one) { continue }
      $all[$f] = [ordered]@{}; Copy-Numbers $one $all[$f]
      if ($null -ne $one.fisso) { $all[$f].fisso = $one.fisso -eq $true }
    }
    if ($all.Count) { $out[$g] = $all }
  }
  New-Item -ItemType Directory -Force (Split-Path $setFile) | Out-Null
  [IO.File]::WriteAllText($setFile, ($out | ConvertTo-Json -Depth 5))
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

# doppio clic sull'icona ad app aperta: la pagina lo scopre al controllo successivo ed esce dal visore
$script:showUntil = [DateTime]::MinValue
function Look-State { @{ mostra = (Get-Date) -lt $script:showUntil; ok = $true; sguardo = [Psvr]::Look; sensibilita = [Psvr]::Sens; visore = [Psvr]::Connected } }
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
try { $server.Start() } catch {   # gia' avviato: riporta sul monitor la pagina, o riaprila se non c'e'
  if ($SoloComandi) { return }
  try { [void](Invoke-WebRequest "${base}mostra" -Method Post -Headers @{ 'X-PSVR' = '1' } -UseBasicParsing -TimeoutSec 5) } catch {}
  if (-not [Psvr]::ShowPage(5000)) { Open-Page }
  return
}
Set-Content -Path $log -Value "avvio $(Get-Date -Format s)" -Encoding UTF8
[Psvr]::StartButtons((Join-Path $Impostazioni 'dimensione-schermo.txt'))
Open-Page
$last = Get-Date
$pending = $server.GetContextAsync()
try {
  # resta attivo finche' la pagina e' aperta o il visore e' acceso
  $m = ''; $restart = $false; $started = (Get-Item -LiteralPath $PSCommandPath).LastWriteTime
  while ([Psvr]::Connected -or ((Get-Date) - $last).TotalSeconds -lt 180) {
    while ([Psvr]::Messages.TryDequeue([ref]$m)) { Log $m }
    # programma aggiornato mentre era aperto: riparte da solo con la versione nuova
    $f = Get-Item -LiteralPath $PSCommandPath -ErrorAction SilentlyContinue
    if ($f -and $f.LastWriteTime -ne $started -and ((Get-Date) - $f.LastWriteTime).TotalSeconds -gt 3) { $restart = $true; break }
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
        if ($path -eq 'ping') { $r = Look-State }
        elseif ($path -eq 'mostra') { $script:showUntil = (Get-Date).AddSeconds(4); Log 'icona: riporto la pagina sul monitor'; $r = @{ ok = $true } }
        elseif ($path -eq 'sguardo') {
          $in = (New-Object IO.StreamReader($ctx.Request.InputStream, [Text.Encoding]::UTF8)).ReadToEnd() | ConvertFrom-Json
          if ($null -ne $in.sensibilita) { [Psvr]::Sens = [int]$in.sensibilita }
          if ($null -ne $in.attivo) { [void][Psvr]::SetLook($in.attivo -eq $true) }
          $r = Look-State
        }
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
} finally { [Psvr]::Close(); $server.Stop(); $server.Close(); Log 'chiuso' }
if ($restart) { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`" -SoloComandi -Porta $Porta -Impostazioni `"$Impostazioni`"" }

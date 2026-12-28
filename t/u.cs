using System; using System.Text; using System.Diagnostics; using System.Runtime.InteropServices;
public class U {
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern IntPtr GetTopWindow(IntPtr h);
  [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint c);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsHungAppWindow(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [StructLayout(LayoutKind.Sequential)] public struct R { public int l, t, r, b; }
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int n);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  static string Proc(IntPtr h) { uint p; GetWindowThreadProcessId(h, out p); try { return Process.GetProcessById((int)p).ProcessName; } catch { return "?"; } }
  static string Name(IntPtr h) { if (h == IntPtr.Zero) return "нет"; var t = new StringBuilder(200); GetWindowText(h, t, 200); return Proc(h) + " «" + t + "»"; }
  static bool Seen(IntPtr h) { if (!IsWindowVisible(h) || IsIconic(h)) return false; int c = 0; DwmGetWindowAttribute(h, 14, out c, 4); return c == 0; }
  public static string Fg() { return Name(GetForegroundWindow()); }
  public static string Top() { for (IntPtr h = GetTopWindow(IntPtr.Zero); h != IntPtr.Zero; h = GetWindow(h, 2)) { if (!Seen(h)) continue; R r; GetWindowRect(h, out r); if (r.r - r.l < 350 || r.b - r.t < 150) continue; return Name(h); } return "нет"; }
  public static string Setup() { return Setup("MrsPimple-Setup"); }
  public static string Setup(string who) { for (IntPtr h = GetTopWindow(IntPtr.Zero); h != IntPtr.Zero; h = GetWindow(h, 2)) { if (!Seen(h) || !Proc(h).StartsWith(who)) continue; R r; GetWindowRect(h, out r); return Name(h) + " " + (r.r - r.l) + "x" + (r.b - r.t) + (IsHungAppWindow(h) ? " ЗАВИСЛО" : ""); } return ""; }
  // масштаб экрана, как на ноутбуках: 0 — 100%, 1 — 125%, 2 — 150%. Возвращает, сколько стало (96 = 100%, 144 = 150%)
  [DllImport("user32.dll", EntryPoint = "SystemParametersInfo")] static extern bool Spi(int a, int b, IntPtr c, int d);
  [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] static extern IntPtr MonitorFromPoint(long p, int f);
  [DllImport("shcore.dll")] static extern int GetDpiForMonitor(IntPtr m, int t, out int x, out int y);
  public static int Scale(int step) { SetThreadDpiAwarenessContext((IntPtr)(-4)); Spi(0x9F, step, IntPtr.Zero, 1); System.Threading.Thread.Sleep(3000); int x = 0, y = 0; GetDpiForMonitor(MonitorFromPoint(0, 1), 0, out x, out y); return x; }
  public static void Max(IntPtr h) { ShowWindow(h, 3); }
  public static void Click(int x, int y) { SetCursorPos(x, y); mouse_event(2, 0, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(60); mouse_event(4, 0, 0, 0, UIntPtr.Zero); }
  public static void Key(byte k) { keybd_event(k, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(30); keybd_event(k, 0, 2, UIntPtr.Zero); }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)] public struct DM { [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string a; public short b, c, size, d; public int fields, px, py, o1, o2; public short e, f, g, h, i; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string j; public short k; public int bpp, w, he, l, hz, m, n, p, q, r, s, t, u; }
  [DllImport("user32.dll")] static extern int EnumDisplaySettings(string d, int m, ref DM dm);
  [DllImport("user32.dll")] static extern int ChangeDisplaySettings(ref DM dm, int f);
  public static int Res(int w, int h) { var dm = new DM(); dm.size = (short)Marshal.SizeOf(typeof(DM)); if (EnumDisplaySettings(null, -1, ref dm) == 0) return -99; dm.w = w; dm.he = h; dm.fields = 0x80000 | 0x100000; return ChangeDisplaySettings(ref dm, 0); }
}

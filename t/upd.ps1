param([string]$Old = '3.0.82', [string]$New = '3.0.83', [string]$Url = '', [int]$Cover = 1, [string]$Lang = 'ru', [int]$Want = 0)   # обновление глазами человека: что видно на экране, пока игра обновляется, и вышла ли она потом вперёд. Cover: пока ставится, человек занят другим окном. Want: 1 — окошко установки обязано быть
$ErrorActionPreference = 'Continue'; [Console]::OutputEncoding = [Text.Encoding]::UTF8; $env:PYTHONUTF8 = 1
$out = "$PWD\out"; New-Item -ItemType Directory -Force $out | Out-Null; $fail = 0; $data = "$env:APPDATA\Миссис Пимпл"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition @'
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
  public static string Setup() { for (IntPtr h = GetTopWindow(IntPtr.Zero); h != IntPtr.Zero; h = GetWindow(h, 2)) { if (!Seen(h) || !Proc(h).StartsWith("MrsPimple-Setup")) continue; R r; GetWindowRect(h, out r); return Name(h) + " " + (r.r - r.l) + "x" + (r.b - r.t) + (IsHungAppWindow(h) ? " ЗАВИСЛО" : ""); } return ""; }
  public static void Max(IntPtr h) { ShowWindow(h, 3); }
  public static void Click(int x, int y) { SetCursorPos(x, y); mouse_event(2, 0, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(60); mouse_event(4, 0, 0, 0, UIntPtr.Zero); }
  public static void Key(byte k) { keybd_event(k, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(30); keybd_event(k, 0, 2, UIntPtr.Zero); }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)] public struct DM { [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string a; public short b, c, size, d; public int fields, px, py, o1, o2; public short e, f, g, h, i; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string j; public short k; public int bpp, w, he, l, hz, m, n, p, q, r, s, t, u; }
  [DllImport("user32.dll")] static extern int EnumDisplaySettings(string d, int m, ref DM dm);
  [DllImport("user32.dll")] static extern int ChangeDisplaySettings(ref DM dm, int f);
  public static int Res(int w, int h) { var dm = new DM(); dm.size = (short)Marshal.SizeOf(typeof(DM)); if (EnumDisplaySettings(null, -1, ref dm) == 0) return -99; dm.w = w; dm.he = h; dm.fields = 0x80000 | 0x100000; return ChangeDisplaySettings(ref dm, 0); }
}
'@
$jpg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'; $ep = New-Object Drawing.Imaging.EncoderParameters 1; $ep.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 85L
function Check($name, $ok) { if ($ok) { Write-Host "OK   $name" } else { Write-Host "FAIL $name"; $script:fail++ } }
function Shot($n) { try { $b = [Windows.Forms.SystemInformation]::VirtualScreen; $m = New-Object Drawing.Bitmap $b.Width, $b.Height; $g = [Drawing.Graphics]::FromImage($m); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size); $m.Save("$out\$n.jpg", $jpg, $ep); $g.Dispose(); $m.Dispose() } catch { Write-Host "экран не снят: $_" } }
function Game { [bool](Get-Process MrsPimple -ErrorAction SilentlyContinue) }
Write-Host "Windows: $((Get-CimInstance Win32_OperatingSystem).Caption), процессор $env:PROCESSOR_ARCHITECTURE, $Old -> $New, занят другим: $Cover, язык $Lang"
Get-Process WWAHost, UserOOBEBroker, CloudExperienceHostBroker, OOBENetworkConnectionFlow -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep 3
Write-Host "экран: код $([U]::Res(1920, 1080)), стало $([Windows.Forms.SystemInformation]::VirtualScreen.Size)"; [U]::Key(0x1B); Start-Sleep 1; [U]::Click(1500, 400); Start-Sleep 1

$p = Start-Process "dl\MrsPimple-Setup-$Old.exe" -ArgumentList '/S' -PassThru; $p.WaitForExit(300000) | Out-Null; $app = "$env:LOCALAPPDATA\Programs\MrsPimple"; $exe = "$app\MrsPimple.exe"; Check "стоит $Old" (Test-Path $exe)
New-Item -ItemType Directory -Force $data | Out-Null; $j = Get-Content t\farm.json -Raw -Encoding UTF8 | ConvertFrom-Json -Depth 60; $j | Add-Member -NotePropertyName lang -NotePropertyValue $Lang -Force; [IO.File]::WriteAllText("$data\ферма.json", ($j | ConvertTo-Json -Depth 60 -Compress))
$y = "$app\resources\app-update.yml"; if ($Url) { (Get-Content $y -Raw) -replace 'url: .*', "url: $Url" | Set-Content $y -NoNewline }; Write-Host "адрес: $((Get-Content $y | Select-String 'url:') -join '')"
Start-Process $exe -ArgumentList '--remote-debugging-port=9333'; node t\drive.mjs old $out; Check 'игра начала ставить обновление' ($LASTEXITCODE -eq 0)

# смотрим на экран, как человек
$t0 = Get-Date; $was = ''; $n = 0; $gone = 0; $box = @(); $back = 0; $busy = $false; $last = -9; $hung = $false
while ($true) {
  $s = ((Get-Date) - $t0).TotalSeconds; $g = Game; $w = [U]::Setup(); if ($w) { if (-not $box.Count) { $box += $s }; $boxEnd = $s; if ($w -like '*ЗАВИСЛО') { $hung = $true } }
  if (-not $g -and -not $gone) { $gone = $s }
  if ($gone -and $Cover -and -not $busy) { $busy = $true; Start-Process notepad; for ($i = 0; $i -lt 20; $i++) { Start-Sleep -Milliseconds 500; $np = Get-Process notepad, Notepad -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1; if ($np) { break } }; if ($np) { [U]::Max($np.MainWindowHandle); Start-Sleep 1; [U]::Click(900, 600); foreach ($k in 72, 69, 76, 76, 79) { [U]::Key($k) } } else { Write-Host 'блокнот не открылся' } }
  if ($gone -and $g -and -not $back) { $back = $s }
  $st = "игра: $(if ($g) { 'открыта' } else { 'закрыта' }) | впереди: $([U]::Top()) | активно: $([U]::Fg()) | окошко: $(if ($w) { $w } else { 'нет' })"
  if ($st -ne $was) { $was = $st; Write-Host ("{0,6:n1} с  {1}" -f $s, $st) }
  if ($s - $last -ge 4) { $last = $s; $n++; Shot ("{0:d2}_{1:d3}с" -f $n, [int]$s) }
  if (($back -and $s - $back -gt 40) -or $s -gt 420) { break }; Start-Sleep -Milliseconds 400
}
Shot '99_конец'; $ver = try { (Get-Content "$app\resources\app\package.json" -Raw | ConvertFrom-Json).version } catch { '' }
Write-Host ("закрылась через {0:n1} с, открылась через {1:n1} с, пусто {2:n1} с; окошко: {3}" -f $gone, $back, ($back - $gone), $(if ($box.Count) { "с {0:n1} по {1:n1} с" -f $box[0], $boxEnd } else { 'не было' }))
Check "стоит $New" ($ver -eq $New); Check 'игра сама открылась' ($back -gt 0); Check 'игра вышла вперёд, её видно' ([U]::Top() -like 'MrsPimple «*'); Write-Host "в конце впереди: $([U]::Top()), активно: $([U]::Fg())"
if ($Want) { Check 'окошко установки было' ($box.Count -gt 0); Check 'окошко не зависало' (-not $hung); Check 'окошко закрылось' (-not [U]::Setup()) }
Get-Content "$data\обновление.log" -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match 'ставлю|ошибка|!!|To download' } | Select-Object -Last 6 | ForEach-Object { $_.Substring(0, [Math]::Min(220, $_.Length)) }
Write-Host "ИТОГ: провалов $fail"; exit $fail

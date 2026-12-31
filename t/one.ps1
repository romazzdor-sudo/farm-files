param([string]$Name = 'look', [string]$Farm = 'farm18', [string]$New = '3.0.86')   # Name: одна проверка или несколько через запятую
$ErrorActionPreference = 'Continue'; [Console]::OutputEncoding = [Text.Encoding]::UTF8; $out = "$PWD\out"; New-Item -ItemType Directory -Force $out | Out-Null
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Runtime.InteropServices;
public class W {
  [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h, int id);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string Text(IntPtr h) { var s = new StringBuilder(200); GetWindowText(h, s, 200); return s.ToString(); }
  public static void Click(IntPtr h) { PostMessage(h, 0x00F5, IntPtr.Zero, IntPtr.Zero); }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)] public struct DM { [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string a; public short b, c, size, d; public int fields, px, py, o1, o2; public short e, f, g, h, i; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string j; public short k; public int bpp, w, he, l, hz, m, n, p, q, r, s, t, u; }
  [DllImport("user32.dll")] static extern int EnumDisplaySettings(string d, int m, ref DM dm);
  [DllImport("user32.dll")] static extern int ChangeDisplaySettings(ref DM dm, int f);
  public static int Res(int w, int h) { var dm = new DM(); dm.size = (short)Marshal.SizeOf(typeof(DM)); if (EnumDisplaySettings(null, -1, ref dm) == 0) return -99; dm.w = w; dm.he = h; dm.fields = 0x80000 | 0x100000; return ChangeDisplaySettings(ref dm, 0); }
}
'@
$p = Start-Process "dl\MrsPimple-Setup-$New.exe" -ArgumentList '/S' -PassThru; $p.WaitForExit(300000) | Out-Null; $exe = "$env:LOCALAPPDATA\Programs\MrsPimple\MrsPimple.exe"; Write-Host "установлена: $(Test-Path $exe)"
Start-Sleep 5; Get-Process MrsPimple -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Write-Host "экран: код $([W]::Res(1920, 1080)), стало $([Windows.Forms.SystemInformation]::VirtualScreen.Size)"
$bad = 0
foreach ($n in ($Name -split ',')) {
  $help = $n -like '*86' -or $n -like 'mouse_*'; $f = if ($help) { 'farm' } else { $Farm }; $d = "$env:RUNNER_TEMP\one_$n"; New-Item -ItemType Directory -Force $d | Out-Null; if ($f) { Copy-Item "t\$f.json" "$d\ферма.json" }   # проверкам с помощниками из pre.js нужна ферма 10 уровня
  $pre = "const OUT='$($out -replace '\\', '/')/';"; if ($n -eq 'slow') { $pre = 'const FPS=60, SEK=40;' } elseif ($n -in 'monkey', 'windows', 'freeze') { $pre = 'const SEED=7, N=1200;' }
  $body = Get-Content "t\$n.js" -Raw -Encoding UTF8; if ($help) { $body = (Get-Content t\pre.js -Raw -Encoding UTF8) + "`ntry{`n" + $body + "`n}catch(e){ window.__ready=String(e&&e.stack||e); r.ОШИБКА_СЦЕНАРИЯ=String(e&&e.stack||e).slice(0,700); return fin(); }" }
  Set-Content "$d\s.js" ($pre + "`n" + $body) -Encoding UTF8; $env:MRS_SHOT = "$out\игра_$n.png"; $env:MRS_SCRIPT = "$d\s.js"; $env:MRS_DATA = $d; $env:MRS_W = 1536; $env:MRS_H = 864
  $a = @('--force-device-scale-factor=1.25'); $hand = Test-Path "t\$n.mjs"; if ($hand) { $a += '--remote-debugging-port=9333' }
  $t = Get-Date; $q = Start-Process $exe -ArgumentList $a -PassThru -RedirectStandardOutput "$d\o.txt"; if ($hand) { node "t\$n.mjs" }
  if (-not $q.WaitForExit(1500000)) { Get-Process MrsPimple -ErrorAction SilentlyContinue | Stop-Process -Force }
  $o = Get-Content "$d\o.txt" -Encoding UTF8 | Where-Object { $_ -match 'РЕЗУЛЬТАТ|ОШИБКА' }; Write-Host "${n} ($([int]((Get-Date) - $t).TotalSeconds) с): $($o -join ' ')"; if (-not ($o -match 'РЕЗУЛЬТАТ')) { Write-Host "ОШИБКА: $n не дошла до конца"; $bad++ }
  Get-ChildItem $d -Recurse -Filter "*2027*.jpg" -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "файл открытки: $($_.FullName) $($_.Length)"; Copy-Item $_.FullName "$out\$($_.Directory.Name) - $($_.Name)" }
}
exit $bad

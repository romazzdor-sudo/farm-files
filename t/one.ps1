param([string]$Name = 'look', [string]$Farm = 'farm18', [string]$New = '3.0.85')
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
$d = "$env:RUNNER_TEMP\one"; New-Item -ItemType Directory -Force $d | Out-Null; if ($Farm) { Copy-Item "t\$Farm.json" "$d\ферма.json" }
$pre = if ($Name -in 'look', 'ny', 'ny2') { "const OUT='$($out -replace '\\', '/')/';" } elseif ($Name -eq 'slow') { 'const FPS=60, SEK=40;' } else { 'const SEED=7, N=1200;' }
Set-Content "$d\s.js" ($pre + "`n" + (Get-Content "t\$Name.js" -Raw -Encoding UTF8)) -Encoding UTF8
$env:MRS_SHOT = "$out\игра.png"; $env:MRS_SCRIPT = "$d\s.js"; $env:MRS_DATA = $d; $env:MRS_W = 1536; $env:MRS_H = 864
$q = Start-Process $exe -ArgumentList '--force-device-scale-factor=1.25' -PassThru -RedirectStandardOutput "$d\o.txt"; if (-not $q.WaitForExit(1200000)) { Get-Process MrsPimple -ErrorAction SilentlyContinue | Stop-Process -Force }
$o = Get-Content "$d\o.txt" -Encoding UTF8 | Where-Object { $_ -match 'РЕЗУЛЬТАТ|ОШИБКА' }; Write-Host "${Name}: $($o -join ' ')"; Get-ChildItem $d -Recurse -Filter "*2027*.jpg" -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "файл открытки: $($_.FullName) $($_.Length)"; Copy-Item $_.FullName "$out\$($_.Directory.Name) - $($_.Name)" }; if (-not ($o -match 'РЕЗУЛЬТАТ')) { exit 1 }

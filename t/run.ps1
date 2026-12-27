param([string]$Dir = '', [string]$Fps = '', [int]$Gui = 0, [string]$Old = '3.0.82', [string]$New = '3.0.83', [int]$Real = 0, [string]$Url = '')   # Real: обновляемся с настоящей страницы, как у человека; Url: с другого адреса (пробный выпуск на GitHub)
$ErrorActionPreference = 'Continue'; [Console]::OutputEncoding = [Text.Encoding]::UTF8; $env:PYTHONUTF8 = 1
$out = "$PWD\out"; New-Item -ItemType Directory -Force $out | Out-Null; $fail = 0; $data = "$env:APPDATA\Миссис Пимпл"; $docs = [Environment]::GetFolderPath('MyDocuments') + '\Миссис Пимпл'; $desk = [Environment]::GetFolderPath('Desktop'); $lnk = "$desk\Ферма Миссис Пимпл.lnk"; $menu = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Ферма Миссис Пимпл.lnk"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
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
function Check($name, $ok) { if ($ok) { Write-Host "OK   $name" } else { Write-Host "FAIL $name"; $script:fail++ } }
function Screen($n) { try { $b = [Windows.Forms.SystemInformation]::VirtualScreen; $m = New-Object Drawing.Bitmap $b.Width, $b.Height; $g = [Drawing.Graphics]::FromImage($m); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size); $m.Save("$out\$n.png") } catch { Write-Host "экран не снят: $_" } }
function Reg { Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'Ферма Миссис*' } | Select-Object -First 1 }
function Game { [bool](Get-Process MrsPimple -ErrorAction SilentlyContinue) }
function Kill-Game { Get-Process MrsPimple -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep 3 }
function Wipe($un, $exe) { Start-Process "$(Split-Path $exe)\$(Split-Path $un -Leaf)" -ArgumentList '/S' -Wait; for ($i = 0; $i -lt 90 -and (Test-Path $exe); $i++) { Start-Sleep 1 } }
Write-Host "Windows: $((Get-CimInstance Win32_OperatingSystem).Caption), процессор $env:PROCESSOR_ARCHITECTURE"

# 0. новая версия на чистом компьютере, с окнами установщика — как у человека
if ($Gui) {
  Get-Process WWAHost, UserOOBEBroker, CloudExperienceHostBroker, OOBENetworkConnectionFlow -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep 3
  $t = Get-Date; Start-Process "dl\MrsPimple-Setup-$New.exe" | Out-Null; $seen = $false; $n = 1
  for ($i = 0; $i -lt 400; $i++) { Start-Sleep 1; $w = Get-Process | Where-Object { $_.ProcessName -like 'MrsPimple-Setup*' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
    if (-not $w) { if ($seen -and $n -gt 2) { break } else { continue } }
    $seen = $true; $b = [W]::GetDlgItem($w.MainWindowHandle, 1); $x = [W]::Text($b); if ($x -and [W]::IsWindowEnabled($b) -and $n -le 8) { Start-Sleep 1; Screen "уст_$n"; Write-Host "установщик: «$($w.MainWindowTitle)», кнопка «$x»"; [W]::Click($b); $n++; Start-Sleep 3 } }
  Write-Host "установка с окнами: $([int]((Get-Date) - $t).TotalSeconds) с, шагов $($n - 1)"; for ($i = 0; $i -lt 60 -and -not (Game); $i++) { Start-Sleep 1 }
  $r = Reg; $un = ($r.UninstallString -split '"')[1]; $exe = "$(Split-Path $un)\MrsPimple.exe"; Write-Host "в системе: $($r.DisplayName) $($r.DisplayVersion), папка $(Split-Path $un)"
  Check "установка с окнами: версия $New" ((Test-Path $exe) -and $r.DisplayVersion -eq $New); Check 'установщик сам поставил ярлык на рабочий стол' (Test-Path $lnk); Check 'ярлык в Пуске после установки' (Test-Path $menu); Check 'игра открылась из установщика' (Game)
  Start-Sleep 60; Screen 'уст_игра'; Kill-Game; Remove-Item $data, $docs -Recurse -Force -ErrorAction SilentlyContinue
  Start-Process $exe -ArgumentList '--remote-debugging-port=9333'; node t\drive.mjs fresh $out; for ($i = 0; $i -lt 60 -and (Game); $i++) { Start-Sleep 1 }; Check 'кнопка «Выйти из игры» закрывает игру' (-not (Game)); Check 'новая ферма записана' (Test-Path "$data\ферма.json"); Kill-Game
  Get-ChildItem $data, "$docs\Копии фермы" -ErrorAction SilentlyContinue | Where-Object { -not $_.PSIsContainer } | ForEach-Object { Write-Host "  файл $($_.Name) $($_.Length)" }
  Wipe $un $exe; Check 'удаляется чисто (после установки с окнами)' (-not (Test-Path $exe)); Check 'ярлык убран (после установки с окнами)' (-not (Test-Path $lnk)); Remove-Item $data, $docs -Recurse -Force -ErrorAction SilentlyContinue
}

# 1. ставим старую версию
$a = @('/S'); if ($Dir) { $a += "/D=$Dir" }
$t = Get-Date; $p = Start-Process "dl\MrsPimple-Setup-$Old.exe" -ArgumentList $a -PassThru; $p.WaitForExit(300000) | Out-Null; Write-Host "установка: $([int]((Get-Date) - $t).TotalSeconds) с, код $($p.ExitCode)"
$r = Reg; Write-Host "в системе: $($r.DisplayName) $($r.DisplayVersion)"; $un = ($r.UninstallString -split '"')[1]; $app = Split-Path $un; Write-Host "папка: $app"; $exe = "$app\MrsPimple.exe"
Check "старая версия $Old установлена" ((Test-Path $exe) -and $r.DisplayVersion -eq $Old); if ($Dir) { Check 'папка та, что выбрали' ($app -like "$Dir*") }
Check 'ярлык в Пуске' (Test-Path $menu)
# ярлык на рабочем столе ставит последняя страница установщика (в тихом режиме её нет) — делаем такой же
$w = (New-Object -ComObject WScript.Shell).CreateShortcut("$desk\farm.lnk"); $w.TargetPath = $exe; $w.Save(); Rename-Item "$desk\farm.lnk" "Ферма Миссис Пимпл.lnk"; Check 'ярлык на рабочем столе создан' (Test-Path $lnk)

# 2. кладём ферму, открываем игру; «страница загрузок» — на этом же компьютере
New-Item -ItemType Directory -Force $data | Out-Null; Copy-Item t\farm.json "$data\ферма.json"
$y = "$app\resources\app-update.yml"; Write-Host (Get-Content $y -Raw); $addr = if ($Url) { $Url } else { 'http://127.0.0.1:8791' }; $far = $Real -or $Url; if (-not $Real) { (Get-Content $y -Raw) -replace 'url: .*', "url: $addr" | Set-Content $y -NoNewline }
if (-not $far) { Start-Process node -ArgumentList 't\srv.js', 'dl' -WindowStyle Hidden }
Write-Host "в запасе у установщика: $((Get-ChildItem "$env:LOCALAPPDATA\mrs-pimple-updater" -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $([int]($_.Length/1MB)) МБ" }) -join ', ')"
Start-Process $exe -ArgumentList '--remote-debugging-port=9333'; $env:FPS = $Fps; node t\drive.mjs old $out; $go = $LASTEXITCODE -eq 0; Start-Sleep 2; Screen 'экран_обновляет'; Check 'игра начала ставить обновление' $go; $max = if ($go) { 360 } else { 5 }

# 3. ждём, пока игра закроется, обновится и откроется сама
$t = Get-Date; $ver = ''; for ($i = 0; $i -lt $max; $i++) { Start-Sleep 1; try { $ver = (Get-Content "$app\resources\app\package.json" -Raw -ErrorAction Stop | ConvertFrom-Json).version } catch { $ver = '' }; if ($ver -eq $New -and (Game)) { break } }
Write-Host "обновление заняло $([int]((Get-Date) - $t).TotalSeconds) с"; if (-not $far) { Write-Host "скачано: $([Text.Encoding]::UTF8.GetString((Invoke-WebRequest http://127.0.0.1:8791/sum -UseBasicParsing).RawContentStream.ToArray()))" }
Check "файлы новой версии $New" ($ver -eq $New); Check 'игра сама открылась' (Game); Check "в системе версия $New" ((Reg).DisplayVersion -eq $New)
Check 'папка не изменилась' ((Split-Path (((Reg).UninstallString -split '"')[1])) -eq $app)
Start-Sleep 45; Screen 'экран_после'
Check 'ярлык на рабочем столе остался' (Test-Path $lnk); Check 'ярлык в Пуске остался' (Test-Path $menu)
$c = Get-ChildItem "$docs\Копии фермы" -ErrorAction SilentlyContinue; Write-Host "копии: $($c.Name -join ', ')"; Check 'копия фермы перед обновлением' ([bool]($c | Where-Object Name -like "*перед обновлением $New*"))
Get-Process MrsPimple -ErrorAction SilentlyContinue | ForEach-Object { $_.CloseMainWindow() | Out-Null }; Start-Sleep 8; Kill-Game
$f = Get-Content "$data\ферма.json" -Raw -Encoding UTF8 | ConvertFrom-Json; Write-Host "ферма: монет $($f.coins), уровень $($f.level), построек $($f.objs.Count), версия $($f.ver)"; Check 'ферма цела' ($f.coins -ge 9000 -and $f.objs.Count -ge 70)

# 4. открываем новую версию ещё раз: больше ничего не предлагает
$y2 = Get-Content $y -Raw; Write-Host "адрес после обновления: $(($y2 -split "`n" | Select-String 'url:') -join '')"; if (-not $Real) { $y2 -replace 'url: .*', "url: $addr" | Set-Content $y -NoNewline }
Start-Process $exe -ArgumentList '--remote-debugging-port=9333'; node t\drive.mjs new $out
# второй щелчок по ярлыку: второе окно не открывается
Start-Process $exe; Start-Sleep 8; $n2 = @(Get-Process MrsPimple -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0).Count; Write-Host "окон: $n2"; Check 'второй запуск не открывает вторую игру' ($n2 -le 1)
Kill-Game; Write-Host '--- журнал'; Get-Content "$data\обновление.log" -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^\d{4}' } | Select-Object -Last 25 | ForEach-Object { $_.Substring(0, [Math]::Min(260, $_.Length)) }

# 5. сама игра на Windows: снимки на экране ноутбука, случайные щелчки, все окна
Write-Host "экран 1920x1080: код $([W]::Res(1920, 1080)), стало $([Windows.Forms.SystemInformation]::VirtualScreen.Size)"
$S = @(@('look', "const OUT='$($out -replace '\\', '/')/';", 'farm18', 1200), @('slow', 'const FPS=60, SEK=40;', 'farm18', 400), @('monkey', 'const SEED=171, N=1200;', 'farm18', 900), @('windows', 'const SEED=1, N=1;', 'farm', 1500), @('freeze', '', 'farm18', 1200)); if (-not $Gui) { $S = @(@('slow', 'const FPS=60, SEK=40;', 'farm', 400), @('monkey', 'const SEED=172, N=1200;', 'farm', 900), @('monkey', 'const SEED=5, N=1200;', '', 900), @('freeze', '', 'farm', 1200)) }
if ($far) { $S = @() }; $j = 0; foreach ($k in $S) { $j++; $d = "$env:RUNNER_TEMP\$($k[0])$j"; New-Item -ItemType Directory -Force $d | Out-Null; if ($k[2]) { Copy-Item "t\$($k[2]).json" "$d\ферма.json" }; Set-Content "$d\s.js" ($k[1] + "`n" + (Get-Content "t\$($k[0]).js" -Raw -Encoding UTF8)) -Encoding UTF8
  $env:MRS_SHOT = "$out\игра_$($k[0])$j.png"; $env:MRS_SCRIPT = "$d\s.js"; $env:MRS_DATA = $d; $env:MRS_W = 1536; $env:MRS_H = 864; $t = Get-Date; $q = Start-Process $exe -ArgumentList '--force-device-scale-factor=1.25' -PassThru -RedirectStandardOutput "$d\o.txt"; $done = $q.WaitForExit($k[3] * 1000); if (-not $done) { Kill-Game }
  $o = (Get-Content "$d\o.txt" -Encoding UTF8 | Where-Object { $_ -match 'РЕЗУЛЬТАТ|ОШИБКА' }) -join ' '; Write-Host "$($k[0]) ($([int]((Get-Date) - $t).TotalSeconds) с): $($o.Substring(0, [Math]::Min(3000, $o.Length)))"; $r = $null; try { $r = ((Get-Content "$d\o.txt" -Encoding UTF8 | Where-Object { $_ -match 'РЕЗУЛЬТАТ ' } | Select-Object -First 1) -replace '^.*?РЕЗУЛЬТАТ ', '') | ConvertFrom-Json } catch { }
  Check "сценарий $($k[0]) дошёл до конца" ($null -ne $r); $n = @(@($r.err) + @($r.errs) + @($r.bad) + @($r.untr) + @($r.stretch) | Where-Object { $_ }); if ($n.Count) { Write-Host "  замечания: $(($n | Select-Object -First 12) -join ' | ')" }; Check "$($k[0]): без замечаний" ($n.Count -eq 0) }
'MRS_SHOT', 'MRS_SCRIPT', 'MRS_DATA' | ForEach-Object { Remove-Item "env:$_" }

# 6. удаление: игра уходит, ферма остаётся
Kill-Game; Wipe $un $exe; Check 'удаляется чисто' (-not (Test-Path $exe)); Check 'ярлык убран при удалении' (-not (Test-Path $lnk)); Check 'ферма после удаления цела' (Test-Path "$data\ферма.json")
Write-Host "ИТОГ: провалов $fail"; exit $fail

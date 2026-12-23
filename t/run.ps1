param([string]$Dir = '', [string]$Fps = '')
$ErrorActionPreference = 'Continue'; [Console]::OutputEncoding = [Text.Encoding]::UTF8; $env:PYTHONUTF8 = 1
$out = "$PWD\out"; New-Item -ItemType Directory -Force $out | Out-Null; $fail = 0
function Check($name, $ok) { if ($ok) { Write-Host "OK   $name" } else { Write-Host "FAIL $name"; $script:fail++ } }
function Screen($n) { Add-Type -AssemblyName System.Windows.Forms, System.Drawing; try { $b = [Windows.Forms.SystemInformation]::VirtualScreen; $m = New-Object Drawing.Bitmap $b.Width, $b.Height; $g = [Drawing.Graphics]::FromImage($m); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size); $m.Save("$out\$n.png") } catch { Write-Host "экран не снят: $_" } }
function Reg { Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' | Where-Object { $_.DisplayName -like 'Ферма Миссис*' } }
Write-Host "Windows: $((Get-CimInstance Win32_OperatingSystem).Caption)"
# 1. ставим старую версию
$a = @('/S'); if ($Dir) { $a += "/D=$Dir" }
$t = Get-Date; $p = Start-Process "dl\MrsPimple-Setup-3.0.80.exe" -ArgumentList $a -PassThru; $p.WaitForExit(300000) | Out-Null; Write-Host "установка: $([int]((Get-Date) - $t).TotalSeconds) с, код $($p.ExitCode)"
$r = Reg; Write-Host "в системе: $($r.DisplayName) $($r.DisplayVersion)"; $un = ($r.UninstallString -split '"')[1]; $app = Split-Path $un; Write-Host "папка: $app"; $exe = "$app\MrsPimple.exe"
Check 'старая версия 3.0.80 установлена' ((Test-Path $exe) -and $r.DisplayVersion -eq '3.0.80'); if ($Dir) { Check 'папка та, что выбрали' ($app -like "$Dir*") }
Check 'ярлык в Пуске' (Test-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Ферма Миссис Пимпл.lnk")
# ярлык на рабочем столе ставит последняя страница установщика (в тихом режиме её нет) — делаем такой же
$desk = [Environment]::GetFolderPath('Desktop'); $lnk = "$desk\Ферма Миссис Пимпл.lnk"; $w = (New-Object -ComObject WScript.Shell).CreateShortcut("$desk\farm.lnk"); $w.TargetPath = $exe; $w.Save(); Rename-Item "$desk\farm.lnk" "Ферма Миссис Пимпл.lnk"; Check 'ярлык на рабочем столе создан' (Test-Path $lnk)
# 2. кладём ферму, открываем игру; «страница загрузок» — на этом же компьютере
$data = "$env:APPDATA\Миссис Пимпл"; New-Item -ItemType Directory -Force $data | Out-Null; Copy-Item t\farm.json "$data\ферма.json"
$y = "$app\resources\app-update.yml"; Write-Host (Get-Content $y -Raw); (Get-Content $y -Raw) -replace 'url: .*', 'url: http://127.0.0.1:8791' | Set-Content $y -NoNewline
Start-Process node -ArgumentList 't\srv.js', 'dl' -WindowStyle Hidden
Write-Host "в запасе у установщика: $((Get-ChildItem "$env:LOCALAPPDATA\mrs-pimple-updater" -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $([int]($_.Length/1MB)) МБ" }) -join ', ')"
Start-Process $exe -ArgumentList '--remote-debugging-port=9333'; $env:FPS = $Fps; node t\drive.mjs old $out; Start-Sleep 2; Screen 'экран_обновляет'
# 3. ждём, пока игра закроется, обновится и откроется сама
$t = Get-Date; $ver = ''; for ($i = 0; $i -lt 240; $i++) { Start-Sleep 1; try { $ver = (Get-Content "$app\resources\app\package.json" -Raw -ErrorAction Stop | ConvertFrom-Json).version } catch { $ver = '' }; if ($ver -eq '3.0.81' -and (Get-Process MrsPimple -ErrorAction SilentlyContinue)) { break } }
Write-Host "обновление заняло $([int]((Get-Date) - $t).TotalSeconds) с"; Write-Host "скачано: $([Text.Encoding]::UTF8.GetString((Invoke-WebRequest http://127.0.0.1:8791/sum -UseBasicParsing).RawContentStream.ToArray()))"
Check 'файлы новой версии 3.0.81' ($ver -eq '3.0.81'); Check 'игра сама открылась' ([bool](Get-Process MrsPimple -ErrorAction SilentlyContinue)); Check 'в системе версия 3.0.81' ((Reg).DisplayVersion -eq '3.0.81')
Check 'папка не изменилась' ((Split-Path (((Reg).UninstallString -split '"')[1])) -eq $app)
Start-Sleep 25; Screen 'экран_после'
Check 'ярлык на рабочем столе остался' (Test-Path $lnk); Check 'ярлык в Пуске остался' (Test-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Ферма Миссис Пимпл.lnk")
$c = Get-ChildItem ([Environment]::GetFolderPath('MyDocuments') + '\Миссис Пимпл\Копии фермы') -ErrorAction SilentlyContinue; Write-Host "копии: $($c.Name -join ', ')"; Check 'копия фермы перед обновлением' ([bool]($c | Where-Object Name -like '*перед обновлением 3.0.81*'))
Get-Process MrsPimple -ErrorAction SilentlyContinue | ForEach-Object { $_.CloseMainWindow() | Out-Null }; Start-Sleep 5; Get-Process MrsPimple -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
$f = Get-Content "$data\ферма.json" -Raw -Encoding UTF8 | ConvertFrom-Json; Write-Host "ферма: монет $($f.coins), уровень $($f.level), построек $($f.objs.Count), версия $($f.ver)"; Check 'ферма цела' ($f.coins -ge 9000 -and $f.objs.Count -ge 70)
# 4. открываем с ярлыка-версии ещё раз: больше ничего не предлагает
$y2 = Get-Content $y -Raw; Write-Host "адрес после обновления: $(($y2 -split "`n" | Select-String 'url:') -join '')"; $y2 -replace 'url: .*', 'url: http://127.0.0.1:8791' | Set-Content $y -NoNewline
Start-Process $exe -ArgumentList '--remote-debugging-port=9333'; node t\drive.mjs new $out
# второй щелчок по ярлыку: второе окно не открывается
$n1 = (Get-Process MrsPimple | Where-Object MainWindowHandle -ne 0).Count; Start-Process $exe; Start-Sleep 6; $n2 = @(Get-Process MrsPimple | Where-Object MainWindowHandle -ne 0).Count; Write-Host "окон: $n2"; Check 'второй запуск не открывает вторую игру' ($n2 -le 1)
Get-Process MrsPimple -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
Write-Host '--- журнал'; Get-Content "$data\обновление.log" -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^\d{4}' } | Select-Object -Last 25 | ForEach-Object { $_.Substring(0, [Math]::Min(260, $_.Length)) }
# 5. сама игра на Windows: случайные щелчки и окна
foreach ($k in @(@('monkey', 'const SEED=171, N=500;'), @('windows', 'const SEED=1, N=1;'))) { $d = "$env:RUNNER_TEMP\$($k[0])"; New-Item -ItemType Directory -Force $d | Out-Null; Copy-Item t\farm.json "$d\ферма.json"; Set-Content "$d\s.js" ($k[1] + "`n" + (Get-Content "t\$($k[0]).js" -Raw -Encoding UTF8)) -Encoding UTF8
  $env:MRS_SHOT = "$out\игра_$($k[0]).png"; $env:MRS_SCRIPT = "$d\s.js"; $env:MRS_DATA = $d; $env:MRS_W = 1536; $env:MRS_H = 864; $q = Start-Process $exe -PassThru -RedirectStandardOutput "$d\o.txt"; $done = $q.WaitForExit(420000); if (-not $done) { $q | Stop-Process -Force }
  $o = (Get-Content "$d\o.txt" -Encoding UTF8 | Where-Object { $_ -match 'РЕЗУЛЬТАТ|ОШИБКА' }) -join ' '; Write-Host "$($k[0]): $($o.Substring(0, [Math]::Min(1800, $o.Length)))"; Check "сценарий $($k[0]) дошёл до конца" ($o -match 'РЕЗУЛЬТАТ') }
'MRS_SHOT', 'MRS_SCRIPT', 'MRS_DATA' | ForEach-Object { Remove-Item "env:$_" }
# 6. удаление: игра уходит, ферма остаётся
Start-Process "$app\$(Split-Path $un -Leaf)" -ArgumentList '/S' -Wait; for ($i = 0; $i -lt 60 -and (Test-Path $exe); $i++) { Start-Sleep 1 }; Check 'удаляется чисто' (-not (Test-Path $exe)); Check 'ярлык убран при удалении' (-not (Test-Path $lnk)); Check 'ферма после удаления цела' (Test-Path "$data\ферма.json")
Write-Host "ИТОГ: провалов $fail"; exit $fail

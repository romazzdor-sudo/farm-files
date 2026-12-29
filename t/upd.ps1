param([string]$Old = '3.0.82', [string]$New = '3.0.83', [string]$Url = '', [int]$Cover = 1, [string]$Lang = 'ru', [int]$Want = 0, [int]$Scale = 0, [int]$All = 0)   # обновление глазами человека: что видно на экране, пока игра обновляется, и вышла ли она потом вперёд. Cover: пока ставится, человек занят другим окном. Want: 1 — окошко установки обязано быть. Scale: масштаб экрана, как на ноутбуках, 1 — 125%, 2 — 150%. All: 1 — игру ставили «для всех пользователей»
$ErrorActionPreference = 'Continue'; [Console]::OutputEncoding = [Text.Encoding]::UTF8; $env:PYTHONUTF8 = 1
$out = "$PWD\out"; New-Item -ItemType Directory -Force $out | Out-Null; $fail = 0; $data = "$env:APPDATA\Миссис Пимпл"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition (Get-Content t\u.cs -Raw -Encoding UTF8)
$jpg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'; $ep = New-Object Drawing.Imaging.EncoderParameters 1; $ep.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 85L
function Check($name, $ok) { if ($ok) { Write-Host "OK   $name" } else { Write-Host "FAIL $name"; $script:fail++ } }
function Shot($n) { try { $b = [Windows.Forms.SystemInformation]::VirtualScreen; $m = New-Object Drawing.Bitmap $b.Width, $b.Height; $g = [Drawing.Graphics]::FromImage($m); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size); $m.Save("$out\$n.jpg", $jpg, $ep); $g.Dispose(); $m.Dispose() } catch { Write-Host "экран не снят: $_" } }
function Game { [bool](Get-Process MrsPimple -ErrorAction SilentlyContinue) }
Write-Host "Windows: $((Get-CimInstance Win32_OperatingSystem).Caption), процессор $env:PROCESSOR_ARCHITECTURE, $Old -> $New, занят другим: $Cover, язык $Lang"
Get-Process WWAHost, UserOOBEBroker, CloudExperienceHostBroker, OOBENetworkConnectionFlow -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep 3
Write-Host "экран: код $([U]::Res(1920, 1080)), стало $([Windows.Forms.SystemInformation]::VirtualScreen.Size)"; [U]::Key(0x1B); Start-Sleep 1; [U]::Click(1500, 400); Start-Sleep 1

if ($Scale) { $d = [U]::Scale($Scale); Write-Host "масштаб экрана: $([int]($d / 0.96))%"; Check 'масштаб экрана сменился' ($d -eq 96 + 24 * $Scale) }
function Regs { @(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'Ферма Миссис*' }) }
$p = Start-Process "dl\MrsPimple-Setup-$Old.exe" -ArgumentList $(if ($All) { '/allusers', '/S' } else { '/S' }) -PassThru; $p.WaitForExit(300000) | Out-Null; $app = if ($All) { Split-Path (@(Regs)[0].UninstallString -split '"')[1] } else { "$env:LOCALAPPDATA\Programs\MrsPimple" }; Write-Host "папка игры: $app"; $exe = "$app\MrsPimple.exe"; Check "стоит $Old" (Test-Path $exe)
New-Item -ItemType Directory -Force $data | Out-Null; $j = Get-Content t\farm.json -Raw -Encoding UTF8 | ConvertFrom-Json -Depth 60; $j | Add-Member -NotePropertyName lang -NotePropertyValue $Lang -Force; [IO.File]::WriteAllText("$data\ферма.json", ($j | ConvertTo-Json -Depth 60 -Compress))
$y = "$app\resources\app-update.yml"; if ($Url) { (Get-Content $y -Raw) -replace 'url: .*', "url: $Url" | Set-Content $y -NoNewline }; Write-Host "адрес: $((Get-Content $y | Select-String 'url:') -join '')"
Start-Process $exe -ArgumentList '--remote-debugging-port=9333'; for ($i = 0; $i -lt 60 -and -not (Game); $i++) { Start-Sleep 1 }
$drv = Start-Process node -ArgumentList 't\drive.mjs', 'old', "`"$out`"" -NoNewWindow -PassThru; $null = $drv.Handle; $w0 = Get-Date; $d0 = $null   # нажимает «Обновить» сам по себе, а мы с этой же секунды смотрим на экран
while ((Game) -and ((Get-Date) - $w0).TotalSeconds -lt 900) { if ($drv.HasExited) { if ($drv.ExitCode) { break }; if (-not $d0) { $d0 = Get-Date } elseif (((Get-Date) - $d0).TotalSeconds -gt 90) { break } }; Start-Sleep -Milliseconds 100 }

# смотрим на экран, как человек
$t0 = Get-Date; $was = ''; $n = 0; $gone = if (Game) { 0 } else { 0.001 }; $box = @(); $back = 0; $busy = $false; $last = -9; $hung = $false; $front = 0; $under = ''   # front: когда игра вышла вперёд; under: что потом легло поверх неё
while ($true) {
  Get-Process wsl -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue   # окно самого сервера, у человека его нет: ложится поверх игры
  $s = ((Get-Date) - $t0).TotalSeconds; $g = Game; $w = [U]::Setup(); if ($w) { if (-not $box.Count) { $box += $s }; $boxEnd = $s; if ($w -like '*ЗАВИСЛО') { $hung = $true } }
  if (-not $g -and -not $gone) { $gone = $s }
  if ($gone -and $Cover -and -not $busy) { $busy = $true; Start-Process notepad; for ($i = 0; $i -lt 20; $i++) { Start-Sleep -Milliseconds 500; $np = Get-Process notepad, Notepad -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1; if ($np) { break } }; if ($np) { [U]::Max($np.MainWindowHandle); Start-Sleep 1; [U]::Click(900, 600); foreach ($k in 72, 69, 76, 76, 79) { [U]::Key($k) } } else { Write-Host 'блокнот не открылся' } }
  if ($gone -and $g -and -not $back) { $back = $s }
  $top = [U]::Top(); if ($back) { if ($top -like 'MrsPimple «*') { if (-not $front) { $front = $s }; $under = '' } elseif ($front -and -not $under) { $under = $top } }
  $st = "игра: $(if ($g) { 'открыта' } else { 'закрыта' }) | впереди: $top | активно: $([U]::Fg()) | окошко: $(if ($w) { $w } else { 'нет' })"
  if ($st -ne $was) { $was = $st; Write-Host ("{0,6:n1} с  {1}" -f $s, $st) }
  if ($s - $last -ge $(if ($s -lt 20) { 2 } else { 4 })) { $last = $s; $n++; Shot ("{0:d2}_{1:d3}с" -f $n, [int]$s) }
  if (($back -and $s - $back -gt 40) -or $s -gt 420) { break }; Start-Sleep -Milliseconds 400
}
$drv.WaitForExit(60000) | Out-Null; Check 'игра начала ставить обновление' ($gone -gt 0 -and $drv.ExitCode -eq 0)
Shot '99_конец'; $ver = try { (Get-Content "$app\resources\app\package.json" -Raw | ConvertFrom-Json).version } catch { '' }
Write-Host ("игра закрылась в {0:HH:mm:ss}; после этого: окошко {1}, игра открылась через {2:n1} с" -f $t0, $(if ($box.Count) { "с {0:n1} по {1:n1} с" -f $box[0], $boxEnd } else { 'не появлялось' }), $back)
Check "стоит $New" ($ver -eq $New); Check 'игра сама открылась' ($back -gt 0); Check 'игра вышла вперёд, её видно' ($front -gt 0 -and $under -notlike 'notepad*'); Write-Host ("вышла вперёд через {0:n1} с после открытия{1}" -f ($front - $back), $(if ($under) { "; потом поверх неё появилось чужое окно: $under" } else { ', и осталась впереди' }))
$r = @(Regs); Write-Host "в системе: $(($r | ForEach-Object { "$($_.DisplayName) $($_.DisplayVersion), $(if ($_.PSPath -like '*LOCAL_MACHINE*') { 'для всех' } else { 'для одного' })" }) -join '; ')"; Check 'игра в системе одна, новая' ($r.Count -eq 1 -and $r[0].DisplayVersion -eq $New)
if ($Want) { Check 'окошко установки было' ($box.Count -gt 0); Check 'окошко не зависало' (-not $hung); Check 'окошко закрылось' (-not [U]::Setup()) }
Get-Content "$data\обновление.log" -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match 'ставлю|ошибка|!!|To download' } | Select-Object -Last 6 | ForEach-Object { $_.Substring(0, [Math]::Min(220, $_.Length)) }
Write-Host "ИТОГ: провалов $fail"; exit $fail

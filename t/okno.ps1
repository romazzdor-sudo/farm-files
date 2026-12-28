# окошко установки отдельно от игры: маленький пробный установщик, снимки каждую секунду
$ErrorActionPreference = 'Continue'; [Console]::OutputEncoding = [Text.Encoding]::UTF8; $out = "$PWD\out"; New-Item -ItemType Directory -Force $out | Out-Null; $fail = 0; $data = "$env:APPDATA\Миссис Пимпл"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition (Get-Content t\u.cs -Raw -Encoding UTF8)
function Check($name, $ok) { if ($ok) { Write-Host "OK   $name" } else { Write-Host "FAIL $name"; $script:fail++ } }
function Shot($n) { try { $b = [Windows.Forms.SystemInformation]::VirtualScreen; $m = New-Object Drawing.Bitmap $b.Width, $b.Height; $g = [Drawing.Graphics]::FromImage($m); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size); $m.Save("$out\$n.png"); $g.Dispose(); $m.Dispose() } catch { Write-Host "экран не снят: $_" } }
Get-Process WWAHost, UserOOBEBroker, CloudExperienceHostBroker, OOBENetworkConnectionFlow -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep 3
Write-Host "Windows: $((Get-CimInstance Win32_OperatingSystem).Caption), экран: код $([U]::Res(1920, 1080))"; [U]::Key(0x1B); Start-Sleep 1; [U]::Click(1500, 300); Start-Sleep 1
foreach ($l in 'ru', 'uk') {
  New-Item -ItemType Directory -Force $data | Out-Null; $j = Get-Content t\farm.json -Raw -Encoding UTF8 | ConvertFrom-Json -Depth 60; $j | Add-Member -NotePropertyName lang -NotePropertyValue $l -Force; [IO.File]::WriteAllText("$data\ферма.json", ($j | ConvertTo-Json -Depth 60 -Compress)); if ($l -eq 'ru') { Remove-Item "$data\ферма.json" }
  $t0 = Get-Date; $p = Start-Process "dl\okno-test.exe" -PassThru; $was = ''; $seen = 0; $hung = $false; $np = $null; $k = 0
  while (-not $p.HasExited -and ((Get-Date) - $t0).TotalSeconds -lt 60) {
    $s = ((Get-Date) - $t0).TotalSeconds; $w = [U]::Setup('okno-test'); if ($w) { if (-not $seen) { $seen = $s }; if ($w -like '*ЗАВИСЛО') { $hung = $true } }
    $st = "впереди: $([U]::Top()) | активно: $([U]::Fg()) | окошко: $w"; if ($st -ne $was) { $was = $st; Write-Host ("{0,5:n1} с  {1}" -f $s, $st) }
    if ($s -gt $k) { Shot ("{0}_{1:d2}" -f $l, $k); $k++ }
    if (-not $np -and $s -gt 5) { $np = Start-Process notepad -PassThru; Start-Sleep 2; $q = Get-Process notepad, Notepad -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1; if ($q) { [U]::Max($q.MainWindowHandle); Start-Sleep 1; Shot "${l}_закрыто"; $q | Stop-Process -Force } }
    Start-Sleep -Milliseconds 200
  }
  Write-Host ("{0}: окошко появилось через {1:n1} с, установщик закончил через {2:n1} с, код {3}" -f $l, $seen, ((Get-Date) - $t0).TotalSeconds, $p.ExitCode); Get-Content "dl\okno.txt" -Encoding Default -ErrorAction SilentlyContinue
  Check "$l`: окошко было" ($seen -gt 0); Check "$l`: не зависало" (-not $hung); Check "$l`: установщик закончил сам" $p.HasExited; Check "$l`: окошко закрылось" (-not [U]::Setup('okno-test'))
}
Write-Host "ИТОГ: провалов $fail"; exit $fail

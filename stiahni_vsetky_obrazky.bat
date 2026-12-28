@echo off
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=Get-Content -LiteralPath '%~f0' -Raw; iex ($s -split ('#P'+'S#'),2)[1]"
pause
exit /b
#PS#
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
[Net.ServicePointManager]::DefaultConnectionLimit=16
if(-not (Test-Path 'obrazky.txt')){ Write-Host 'Chyba subor obrazky.txt'; return }
$dir=Join-Path $PWD 'obrazky'
New-Item -ItemType Directory -Force $dir | Out-Null
$all=@(Get-Content 'obrazky.txt' | ForEach-Object { $p=$_.Split("`t"); if($p.Count -eq 2){ ,$p } })
$todo=@($all | Where-Object { -not (Test-Path (Join-Path $dir ($_[0]+'.png'))) })
Write-Host "Obrazkov spolu: $($all.Count), treba stiahnut: $($todo.Count). Mozes to prerusit a spustit znova."
$bad=0
for($i=0;$i -lt $todo.Count;$i+=12){
  $batch=$todo[$i..([Math]::Min($i+11,$todo.Count-1))]
  $jobs=@()
  foreach($e in $batch){
    $u=$e[1]; if($u.StartsWith('https://community.akamai.steamstatic.com/economy/image/')){ $u+='/256fx192f' }
    $f=Join-Path $dir ($e[0]+'.png')
    $w=New-Object Net.WebClient
    $jobs+=[pscustomobject]@{t=$w.DownloadFileTaskAsync($u,"$f.tmp");f=$f;w=$w}
  }
  foreach($j in $jobs){
    try{ if(-not $j.t.Wait(30000)){ $j.w.CancelAsync(); throw 'timeout' }; Move-Item -LiteralPath "$($j.f).tmp" $j.f -Force }
    catch{ $bad++; Remove-Item -LiteralPath "$($j.f).tmp" -ErrorAction SilentlyContinue }
    $j.w.Dispose()
  }
  Write-Progress -Activity 'Stahujem obrazky' -Status "$($i+$batch.Count) / $($todo.Count), chyby: $bad" -PercentComplete ([int](100*($i+$batch.Count)/$todo.Count))
}
Set-Content -LiteralPath (Join-Path $dir 'ok.js') -Value 'window.LOCAL=1;' -Encoding ASCII
Write-Host "Hotovo. Chyby: $bad (spusti znova a dotiahnu sa)."

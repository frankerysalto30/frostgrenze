# Zwei Spieler auf einem Windows-Rechner, ueber echte Netzwerkverbindung.
param([string]$Godot)
$a=Start-Process $Godot -ArgumentList "--headless","--path",".","--","--host","--test=coop","--name=Anna","--nospawn","--profile=ctA" -PassThru -NoNewWindow -RedirectStandardOutput h.log -RedirectStandardError h.err
Start-Sleep 1
$b=Start-Process $Godot -ArgumentList "--headless","--path",".","--","--join=127.0.0.1","--test=coop","--name=Ben","--profile=ctB" -PassThru -NoNewWindow -RedirectStandardOutput c.log -RedirectStandardError c.err
$a,$b | Wait-Process -Timeout 150 -ErrorAction SilentlyContinue
$a,$b | Where-Object { -not $_.HasExited } | Stop-Process -Force
Get-Content h.log,c.log | Select-String "^(FAIL|RESULT|INFO)"
Get-Content h.err,c.err | Select-String "SCRIPT ERROR"
$r=Get-Content h.log,c.log | Select-String "^RESULT"
if($r.Count -ne 3 -or ($r | Where-Object { $_ -notmatch "fails=0" })){ throw "Koop-Test fehlgeschlagen" }

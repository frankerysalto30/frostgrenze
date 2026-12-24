# Startet die fertige Version und prueft, ob sie sich auf die angebotene Version 99.0 aktualisiert.
$ErrorActionPreference="Stop"
$user="$env:APPDATA\Godot\app_userdata\Frostgrenze"
$srv=Start-Process python -ArgumentList "-m","http.server","8765","--bind","127.0.0.1","--directory","build\update" -PassThru -WindowStyle Hidden
Start-Sleep 2
Start-Process "build\Frostgrenze\Frostgrenze.exe" -ArgumentList "--headless","--","--update-url=http://127.0.0.1:8765/"
$ok=$false
for($i=0;$i -lt 60 -and -not $ok;$i++){ Start-Sleep 1; $f="$user\version_a\laeuft"; if(Test-Path $f){ $ok=(Get-Content $f) -eq "99.0" } }
Get-Process Frostgrenze -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "laeuft: $($_.Path)"; $_ | Stop-Process -Force }
Stop-Process $srv
Get-ChildItem "$user\logs" -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "--- $($_.Name)"; Get-Content $_.FullName }
if(-not $ok){ throw "Update hat nicht funktioniert" }
Write-Host "Update auf 99.0 laeuft"

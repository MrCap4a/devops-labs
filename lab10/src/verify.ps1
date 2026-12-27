# Executes only against a fresh, uniquely named lab project. Its own volume is removed at the end.
$ErrorActionPreference = 'Stop'
if (!(Test-Path .env)) {throw 'Copy .env.example to .env first'}
$project = 'hotel10verify-' + [guid]::NewGuid().ToString('N').Substring(0,8)
$env:APP_PORT = '18080'
function dc { & docker compose -p $project @args; if ($LASTEXITCODE -ne 0) {throw "docker compose failed: $args"} }
function status($method,$path,$expected,$body) {
  $u="http://127.0.0.1:$env:APP_PORT$path"
  $params=@("-sS","-o","-","-w","`n%{http_code}","-X",$method,$u)
  if ($body) {$params+=@("-H","Content-Type: application/json","--data",$body)}
  $lines = @(& curl.exe @params)
  if ($LASTEXITCODE -ne 0 -or $lines[-1] -ne "$expected") {throw "$method $u expected $expected got $lines"}
  Write-Host "$method $path -> $expected"
  if ($lines.Count -gt 1) {return ($lines[0..($lines.Count-2)] -join "`n")}
}
function ready {
  for ($i=0; $i -lt 30; $i++) {
    if ((curl.exe -s -o NUL -w '%{http_code}' "http://127.0.0.1:$env:APP_PORT/rooms/999999") -eq '404' -and $LASTEXITCODE -eq 0) {return}
    Start-Sleep 1
  }
  throw 'App did not respond'
}
$uri = (Get-Content .env | Where-Object {$_ -like 'DB_DSN=*'} | Select-Object -First 1).Substring(7)
$user = (Get-Content .env | Where-Object {$_ -like 'DB_USER=*'} | Select-Object -First 1).Substring(8)
$db = (Get-Content .env | Where-Object {$_ -like 'DB_NAME=*'} | Select-Object -First 1).Substring(8)
function schema($version,$notes) {
  $result=@(dc exec -T db psql -U $user -d $db -Atc "SELECT version, dirty FROM schema_migrations; SELECT count(*) FROM information_schema.columns WHERE table_name='rooms' AND column_name='notes';")
  if (($result -join " ") -ne "$version|f $notes") {throw "Unexpected schema: $result"}
  Write-Host "Version $version; notes columns: $notes"
}
try {
  dc config --services
  dc up -d --build
  ready
  status GET /healthz 200
  $body='{"hotel_name":"Test Hotel","room_number":"201","price_per_night":3500,"capacity":2}'
  $id=((status POST /rooms 201 $body) | ConvertFrom-Json).id
  status GET "/rooms/$id" 200
  status POST "/rooms/$id/check-in" 200
  status POST "/rooms/$id/check-in" 409
  dc stop
  dc ps -a
  dc down
  dc up -d
  ready
  $saved=(status GET "/rooms/$id" 200) | ConvertFrom-Json
  if (!$saved.occupied) {throw 'Occupied flag not preserved'}
  dc exec -T app sh -c 'id'
  dc logs --no-color app
  schema 2 1
  dc run --rm --no-deps migrate -path=/migrations "-database=$uri" down 1
  schema 1 0
  status GET "/rooms/$id" 200
  dc run --rm --no-deps migrate -path=/migrations "-database=$uri" up
  schema 2 1
  $env:APP_PORT='18081'
  dc up -d
  ready
  status GET "/rooms/$id" 200
  dc down -v
  dc up -d
  ready
  status GET "/rooms/$id" 404
} finally {
  dc down -v
}


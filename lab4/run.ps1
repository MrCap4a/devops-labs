$ErrorActionPreference = 'Stop'
Push-Location "$PSScriptRoot/src"
try {
    if ([IntPtr]::Size -ne 8) { throw 'Нужна 64-разрядная среда' }
    go run ./task1
    if ($LASTEXITCODE) { throw 'task1 failed' }
    '1 2 3 4 5 6 7 8 9 10' | go run ./task2
    if ($LASTEXITCODE) { throw 'task2 failed' }
    go test ./...
    if ($LASTEXITCODE) { throw 'tests failed' }
} finally { Pop-Location }

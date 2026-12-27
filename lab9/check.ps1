$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
function D {
    docker @args
    if ($LASTEXITCODE -ne 0) { throw "docker $args failed ($LASTEXITCODE)" }
}
function Health([string]$id, [string]$expected) {
    for ($i=0; $i -lt 30; $i++) {
        $state = D inspect --format '{{.State.Health.Status}}' $id
        if ($state -eq $expected) { Write-Output "$id : $state"; return }
        Start-Sleep 1
    }
    throw "Expected $expected; got $state"
}
D version
$hadIgnore = Test-Path .dockerignore
$original = if ($hadIgnore) { [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot '.dockerignore')) }
try {
    if ($hadIgnore) { Remove-Item -LiteralPath (Join-Path $PSScriptRoot '.dockerignore') }
    D build --progress=plain -f Dockerfile.naive -t dsh-length-lab9:naive .
    if ($hadIgnore) { [IO.File]::WriteAllBytes((Join-Path $PSScriptRoot '.dockerignore'), $original) }
    else { Copy-Item dockerignore.sample .dockerignore }
    D build --progress=plain -f Dockerfile.naive -t dsh-length-lab9:ignored .
    D build --target plain -t dsh-length-lab9:plain .
    D build --target packed -t dsh-length-lab9:1.0.0 .
    foreach($tag in @('1.0','1','latest','stable')) {
        D tag dsh-length-lab9:1.0.0 "dsh-length-lab9:$tag"
    }
    D images --digests dsh-length-lab9
    foreach($tag in @('naive','ignored','plain','1.0.0')) {
        D image inspect --format '{{index .RepoTags 0}} {{.Id}} {{.Size}}' "dsh-length-lab9:$tag"
    }
    $ids=@()
    try {
        $ok = D run -d -p '127.0.0.1::8080' dsh-length-lab9:1.0.0
        $ids += $ok
        $naive = D run -d -p '127.0.0.1::8080' dsh-length-lab9:naive
        $ids += $naive
        $bad = D run -d -e 'BROKEN_HEALTH=1' dsh-length-lab9:1.0.0
        $ids += $bad
        Health $ok healthy
        Health $bad unhealthy
        $naiveAddress = D port $naive 8080/tcp
        $n = Invoke-RestMethod "http://$naiveAddress/m-to-ft?value=1"
        "naive /m-to-ft?value=1 : $($n.result)"
        if ([Math]::Abs($n.result - 3.280839895) -gt 1e-8) { throw 'naive conversion failed' }
        $addr = D port $ok 8080/tcp
        $expected = @{'m-to-ft'=3.280839895; 'ft-to-m'=0.3048; 'km-to-mi'=0.621371192}
        foreach ($endpoint in @('m-to-ft','ft-to-m','km-to-mi')) {
            $r=Invoke-RestMethod "http://${addr}/${endpoint}?value=1"
            "$endpoint : $($r.result)"
            if($null -eq $r.result -or [Math]::Abs($r.result - $expected[$endpoint]) -gt 1e-8){throw "Invalid result: $endpoint"}
        }
    } finally { foreach($id in $ids){D rm -f $id} }
} finally {
    $ignore = Join-Path $PSScriptRoot '.dockerignore'
    if ($hadIgnore) { [IO.File]::WriteAllBytes($ignore, $original) }
    elseif (Test-Path -LiteralPath $ignore) { Remove-Item -LiteralPath $ignore }
}


# CodeY per-user installer for Windows x64
$ErrorActionPreference = 'Stop'
$version = '0.1.0'
$base = "https://github.com/jackfeicoder/codeY/releases/download/v$version"
$name = "codey-$version-windows-x64.zip"
$dest = Join-Path $env:LOCALAPPDATA "CodeY\$version"
$config = Join-Path $HOME '.codey'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $zip = Join-Path $tmp $name
    $sums = (Invoke-WebRequest "$base/SHA256SUMS.txt" -UseBasicParsing).Content
    if ($sums -is [byte[]]) { $sums = [Text.Encoding]::ASCII.GetString($sums) }
    if ($sums -notmatch ("(?m)^([a-fA-F0-9]{64})  " + [regex]::Escape($name) + "\r?$")) { throw 'Checksum missing' }
    $expected = $Matches[1]
    Invoke-WebRequest "$base/$name" -OutFile $zip -UseBasicParsing
    if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $expected) { throw 'Checksum mismatch' }
    Expand-Archive -LiteralPath $zip -DestinationPath $tmp
    $source = Join-Path $tmp 'codey'
    if ((& "$source\codey.exe" --version) -ne "CodeY $version") { throw 'Launcher check failed' }
    if (Test-Path $dest) { throw "Already installed: $dest" }
    New-Item -ItemType Directory -Path (Split-Path $dest),$config -Force | Out-Null
    Move-Item -LiteralPath $source -Destination $dest
    if (!(Test-Path "$config\.env")) { Copy-Item "$dest\env.example" "$config\.env" }
    if (![Environment]::GetEnvironmentVariable('CODEY_CONFIG_DIR','User')) {
        [Environment]::SetEnvironmentVariable('CODEY_CONFIG_DIR',$config,'User')
    }
    $path = [Environment]::GetEnvironmentVariable('Path','User')
    if (($path -split ';') -notcontains $dest) {
        [Environment]::SetEnvironmentVariable('Path',("$dest;" + $path),'User')
    }
    Write-Host "Installed in $dest. Configure .env in your CODEY_CONFIG_DIR (default: $config). Open a new terminal and run codey --check-config."
} finally {
    if ((Split-Path $tmp -Parent) -eq [IO.Path]::GetTempPath().TrimEnd('\')) {
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }
}

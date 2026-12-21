# Builds a self-contained Linux release in publish/, so the server needs no .NET installed.
#   .\deploy\publish.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$out = Join-Path $root 'publish\linux-x64'

# Bundle the newest .NET 10 patch even if the SDK on this machine is older.
$releases = Invoke-RestMethod 'https://builds.dotnet.microsoft.com/dotnet/release-metadata/10.0/releases.json'
$runtime = $releases.'latest-runtime'

if (Test-Path $out) { Remove-Item $out -Recurse -Force }

dotnet publish "$root\Presentation\Presentation.csproj" -c Release -r linux-x64 --self-contained -o $out `
    -p:RuntimeFrameworkVersion=$runtime -p:PublishSingleFile=true `
    -p:InvariantGlobalization=true -p:DebugType=none
if ($LASTEXITCODE -ne 0) { throw 'Publish failed.' }
Rename-Item (Join-Path $out 'Presentation') 'OAABot'

if (Get-ChildItem $out -Recurse -Filter 'appsettings*.json') { throw 'The release contains an appsettings file.' }

$archive = Join-Path $root 'publish\oaabot-linux-x64.tar.gz'
& "$env:SystemRoot\System32\tar.exe" -czf $archive -C $out .
if ($LASTEXITCODE -ne 0) { throw 'Packing failed.' }
Write-Host "Release with .NET $runtime`: $archive"

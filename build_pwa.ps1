# Run from Windows PowerShell 5.1+ or PowerShell 7. Only build/web is regenerated.
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
if (-not (Test-Path -LiteralPath '.\pubspec.yaml')) { throw 'Extract this package into the Flutter project root (next to pubspec.yaml).' }
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter is not on PATH. Open a terminal with Flutter configured.' }
$utf8 = New-Object System.Text.UTF8Encoding($false)

# Use local rendering resources, not the CDN, for offline startup.
if (Test-Path -LiteralPath '.\build\web') { Remove-Item -LiteralPath '.\build\web' -Recurse -Force }
& flutter build web --release --no-web-resources-cdn
if ($LASTEXITCODE -ne 0) { throw "Flutter web build failed (exit $LASTEXITCODE)." }

$root = (Resolve-Path -LiteralPath '.\build\web').Path
$indexPath = Join-Path $root 'index.html'
$marker = '<!-- PWA_REGISTRATION -->'
$index = [IO.File]::ReadAllText($indexPath)
if (-not $index.Contains($marker)) { throw 'PWA marker missing from web/index.html. Copy the supplied web files before building.' }
$index = $index.Replace($marker, '<script src="pwa-register.js" defer></script>')
[IO.File]::WriteAllText($indexPath, $index, $utf8)
Copy-Item -LiteralPath '.\pwa_tools\pwa-register.js' -Destination (Join-Path $root 'pwa-register.js') -Force
Copy-Item -LiteralPath '.\web\_headers' -Destination (Join-Path $root '_headers') -Force

# Build the precache list from the actual release files, including all bundled fonts.
$files = @(Get-ChildItem -LiteralPath $root -File -Recurse | Where-Object {
    $_.Name -notin @('sw.js', '_headers', 'flutter_service_worker.js') -and $_.Extension -ne '.map'
} | Sort-Object FullName)
$urls = @()
$hashLines = @()
foreach ($file in $files) {
    $relative = $file.FullName.Substring($root.Length + 1).Replace('\', '/')
    $encoded = (($relative -split '/') | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/'
    $urls += './' + $encoded
    $hashLines += $relative + ':' + (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
}
if ($urls -notcontains './index.html' -or $urls -notcontains './flutter_bootstrap.js' -or $urls -notcontains './pwa-register.js') { throw 'Incomplete Flutter build output.' }
$template = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'pwa_tools\sw.template.js'))
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $bytes = $utf8.GetBytes(($hashLines -join "`n") + "`n" + $template)
    $release = ([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant()
} finally { $sha.Dispose() }
$json = ConvertTo-Json -InputObject @($urls) -Compress
$worker = $template.Replace('__RELEASE_HASH__', $release).Replace('__PRECACHE_URLS__', $json)
[IO.File]::WriteAllText((Join-Path $root 'sw.js'), $worker, $utf8)

$tooLarge = @(Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Length -gt 25MB })
if ($tooLarge.Count -gt 0) { Write-Warning 'Some files exceed the Cloudflare 25 MiB per-file limit. Review these before uploading:'; $tooLarge | Select-Object Name, Length | Format-Table }
Write-Host "PWA ready: $root" -ForegroundColor Green
Write-Host "Precache: $($urls.Count) files. Release: $($release.Substring(0,12))"
Write-Host 'Upload the build/web folder to the same Cloudflare Pages project for every release.'

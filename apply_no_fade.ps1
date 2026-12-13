# Phil's Lists - remove all bottom/preview fade overlays.
# Run from the Flutter project root (the folder containing pubspec.yaml).
$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
Set-Location -LiteralPath $root
if (-not (Test-Path -LiteralPath '.\pubspec.yaml')) {
    throw 'Extract this patch into the Flutter project root (the folder containing pubspec.yaml).'
}

$paths = @{
    Home      = '.\lib\screens\home_page.dart'
    Settings  = '.\lib\screens\settings_page.dart'
    ListCard  = '.\lib\widgets\list_card.dart'
    Effects   = '.\lib\widgets\effects.dart'
    Constants = '.\lib\core\constants.dart'
    Main      = '.\lib\main.dart'
}
foreach ($path in $paths.Values) {
    if (-not (Test-Path -LiteralPath $path)) { throw "Required file not found: $path" }
}

function Find-MatchingParen {
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [Parameter(Mandatory = $true)][int]$OpenIndex
    )

    $depth = 0
    $inSingle = $false
    $inDouble = $false
    $inLineComment = $false
    $inBlockComment = $false
    $escaped = $false

    for ($i = $OpenIndex; $i -lt $Text.Length; $i++) {
        $ch = $Text[$i]
        $next = if ($i + 1 -lt $Text.Length) { $Text[$i + 1] } else { [char]0 }

        if ($inLineComment) {
            if ($ch -eq "`n") { $inLineComment = $false }
            continue
        }
        if ($inBlockComment) {
            if ($ch -eq [char]42 -and $next -eq [char]47) {
                $inBlockComment = $false
                $i++
            }
            continue
        }
        if ($inSingle -or $inDouble) {
            if ($escaped) { $escaped = $false; continue }
            if ($ch -eq [char]92) { $escaped = $true; continue }
            if ($inSingle -and $ch -eq [char]39) { $inSingle = $false; continue }
            if ($inDouble -and $ch -eq [char]34) { $inDouble = $false; continue }
            continue
        }

        if ($ch -eq [char]47 -and $next -eq [char]47) {
            $inLineComment = $true
            $i++
            continue
        }
        if ($ch -eq [char]47 -and $next -eq [char]42) {
            $inBlockComment = $true
            $i++
            continue
        }
        if ($ch -eq [char]39) { $inSingle = $true; continue }
        if ($ch -eq [char]34) { $inDouble = $true; continue }

        if ($ch -eq [char]40) { $depth++ }
        elseif ($ch -eq [char]41) {
            $depth--
            if ($depth -eq 0) { return $i }
        }
    }

    throw 'Could not find the matching closing parenthesis. No files have been changed.'
}

function Remove-HomeShaderMask {
    param([string]$Text)

    $shaderToken = 'child: ShaderMask('
    $start = $Text.IndexOf($shaderToken, [StringComparison]::Ordinal)
    if ($start -lt 0) { return $Text } # Already removed.

    $openIndex = $start + $shaderToken.Length - 1
    $closeIndex = Find-MatchingParen -Text $Text -OpenIndex $openIndex
    $listToken = 'child: ListView.builder('
    $listIndex = $Text.IndexOf($listToken, $openIndex, [StringComparison]::Ordinal)

    if ($listIndex -lt 0 -or $listIndex -ge $closeIndex) {
        throw 'Found a ShaderMask in home_page.dart, but could not identify its ListView.builder child. No files have been changed.'
    }

    # Remove the ShaderMask call's closing " ), " while preserving ListView's own closing.
    if ($closeIndex + 1 -ge $Text.Length -or $Text[$closeIndex + 1] -ne ',') {
        throw 'The ShaderMask closing comma was not where expected. No files have been changed.'
    }
    $Text = $Text.Remove($closeIndex, 2)

    # Replace "child: ShaderMask(..., child: " with just "child: ".
    $Text = $Text.Substring(0, $start) + 'child: ' + $Text.Substring($listIndex + 'child: '.Length)

    # Remove the explanatory comments left behind by the old wrapper.
    $Text = [regex]::Replace(
        $Text,
        '(?m)^[ \t]*// Fade the list content itself instead of painting\r?\n[ \t]*// a translucent gradient over the text and cards\.\r?\n',
        ''
    )

    return $Text
}

function Remove-CardPreviewFade {
    param([string]$Text)

    $marker = '// GRADUAL PREVIEW BLUR'
    $markerIndex = $Text.IndexOf($marker, [StringComparison]::Ordinal)
    if ($markerIndex -lt 0) {
        if ($Text.Contains('ProgressiveFade')) {
            throw 'ProgressiveFade is still referenced in list_card.dart but its expected preview block was not found. No files have been changed.'
        }
        return $Text
    }

    $ifToken = 'if (hasHiddenItems && previewProgress > 0)'
    $ifIndex = $Text.IndexOf($ifToken, $markerIndex, [StringComparison]::Ordinal)
    if ($ifIndex -lt 0) { throw 'Could not identify the conditional preview fade block. No files have been changed.' }

    $positionToken = 'Positioned('
    $positionIndex = $Text.IndexOf($positionToken, $ifIndex, [StringComparison]::Ordinal)
    if ($positionIndex -lt 0) { throw 'Could not identify the preview Positioned widget. No files have been changed.' }

    $openIndex = $positionIndex + $positionToken.Length - 1
    $closeIndex = Find-MatchingParen -Text $Text -OpenIndex $openIndex
    $endIndex = $closeIndex + 1
    while ($endIndex -lt $Text.Length -and ($Text[$endIndex] -eq ' ' -or $Text[$endIndex] -eq "`t")) { $endIndex++ }
    if ($endIndex -ge $Text.Length -or $Text[$endIndex] -ne ',') {
        throw 'The preview fade block does not end with the expected comma. No files have been changed.'
    }
    $endIndex++
    if ($endIndex -lt $Text.Length -and $Text[$endIndex] -eq "`r") { $endIndex++ }
    if ($endIndex -lt $Text.Length -and $Text[$endIndex] -eq "`n") { $endIndex++ }

    $lineStart = $Text.LastIndexOf("`n", $markerIndex)
    $lineStart = if ($lineStart -lt 0) { 0 } else { $lineStart + 1 }
    return $Text.Remove($lineStart, $endIndex - $lineStart)
}

# Read and patch in memory first. If a pattern is unexpected, the script stops before writing.
$homePageText = [IO.File]::ReadAllText((Join-Path $root $paths.Home))
$settings = [IO.File]::ReadAllText((Join-Path $root $paths.Settings))
$listCard = [IO.File]::ReadAllText((Join-Path $root $paths.ListCard))
$effects = [IO.File]::ReadAllText((Join-Path $root $paths.Effects))
$constants = [IO.File]::ReadAllText((Join-Path $root $paths.Constants))
$main = [IO.File]::ReadAllText((Join-Path $root $paths.Main))

$homePageText = Remove-HomeShaderMask -Text $homePageText
$homePageText = [regex]::Replace($homePageText, '(?m)^[ \t]*const Positioned\(\s*left:\s*0,\s*right:\s*0,\s*bottom:\s*0,\s*height:\s*(?:bottomFadeHeight|homeFadeHeight),\s*child:\s*BottomBlur\(\)\s*\),[ \t]*\r?\n?', '')
$homePageText = [regex]::Replace($homePageText, '(?:bottomFadeHeight|homeFadeHeight)\s*\+\s*16', 'homeListBottomPadding')

# Remove the Settings bottom overlay and its extra fade-only scroll padding.
$settings = [regex]::Replace($settings, '(?m)^[ \t]*const Positioned\(\s*left:\s*0,\s*right:\s*0,\s*bottom:\s*0,\s*height:\s*bottomFadeHeight,\s*child:\s*BottomBlur\(\)\s*\),[ \t]*\r?\n?', '')
$settings = [regex]::Replace($settings, 'bottomFadeHeight\s*\+\s*20', '20')

# Remove the fading overlay over the fifth-item preview, but keep the preview itself and its animations.
$listCard = Remove-CardPreviewFade -Text $listCard

# No fade widgets remain; retain the part directive so main.dart does not need structural edits.
$effects = "part of '../main.dart';`r`n"

# Remove only fade-specific constants. Keep a small safe scroll clearance for the floating + button.
$constants = [regex]::Replace($constants, '(?m)^[ \t]*const double (?:bottomFadeHeight|homeFadeHeight|blurStrength|cardFadeHeight)\s*=\s*[^;]+;[ \t]*\r?\n?', '')
if ([regex]::IsMatch($constants, '(?m)^[ \t]*const double homeListBottomPadding\s*=')) {
    $constants = [regex]::Replace($constants, '(?m)^[ \t]*const double homeListBottomPadding\s*=\s*[^;]+;', 'const double homeListBottomPadding = 90;')
} else {
    $anchor = 'const double bottomToolbarMargin = 24;'
    if (-not $constants.Contains($anchor)) { throw 'Could not find a safe place to add homeListBottomPadding in constants.dart. No files have been changed.' }
    $constants = $constants.Replace($anchor, "const double homeListBottomPadding = 90;`r`n$anchor")
}

# Remove the now-unused EdgeBlur package import if it is still present.
$main = [regex]::Replace($main, '(?m)^[ \t]*import [\x27\x22]package:scroll_edge_blur/scroll_edge_blur\.dart[\x27\x22];[ \t]*\r?\n?', '')

# Validate that all known fade references have been removed before writing anything.
$checks = @(
    @{ Name = 'home_page.dart'; Text = $homePageText; Pattern = 'ShaderMask|BottomBlur|bottomFadeHeight|homeFadeHeight' },
    @{ Name = 'settings_page.dart'; Text = $settings; Pattern = 'BottomBlur|bottomFadeHeight' },
    @{ Name = 'list_card.dart'; Text = $listCard; Pattern = 'ProgressiveFade|cardFadeHeight' },
    @{ Name = 'effects.dart'; Text = $effects; Pattern = 'ProgressiveFade|BottomBlur|EdgeBlur|ImageFilter' },
    @{ Name = 'constants.dart'; Text = $constants; Pattern = 'bottomFadeHeight|homeFadeHeight|blurStrength|cardFadeHeight' },
    @{ Name = 'main.dart'; Text = $main; Pattern = 'scroll_edge_blur' }
)
foreach ($check in $checks) {
    if ([regex]::IsMatch($check.Text, $check.Pattern)) {
        throw "Validation failed: fade-related code remains in $($check.Name). No files have been changed."
    }
}

# Back up every file before writing.
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$backupDir = Join-Path $root ".backup_no_fade_$stamp"
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
foreach ($key in $paths.Keys) {
    $source = Join-Path $root $paths[$key]
    $relative = $paths[$key].Substring(2)
    $destination = Join-Path $backupDir $relative
    $destinationDir = Split-Path -Parent $destination
    New-Item -ItemType Directory -Path $destinationDir -Force | Out-Null
    Copy-Item -LiteralPath $source -Destination $destination -Force
}

$utf8 = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText((Join-Path $root $paths.Home), $homePageText, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Settings), $settings, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.ListCard), $listCard, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Effects), $effects, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Constants), $constants, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Main), $main, $utf8)

Write-Host ''
Write-Host 'Phil''s Lists: all bottom/preview fade overlays removed.' -ForegroundColor Green
Write-Host "Backup created: $backupDir" -ForegroundColor Cyan
Write-Host 'Animations unrelated to the fade overlays were preserved.'
Write-Host 'Next: flutter analyze; flutter test; flutter run -d emulator-5554'

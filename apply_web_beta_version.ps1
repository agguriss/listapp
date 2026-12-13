$ErrorActionPreference = 'Stop'

# Run this script from the Flutter project root (next to pubspec.yaml).
$root = $PSScriptRoot
$settingsPath = Join-Path $root 'lib\screens\settings_page.dart'
$localizationPath = Join-Path $root 'lib\core\localization.dart'
$pubspecPath = Join-Path $root 'pubspec.yaml'
$changesPath = Join-Path $root 'CHANGES.txt'

foreach ($path in @($settingsPath, $localizationPath, $pubspecPath)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Required project file not found: $path"
    }
}

$utf8 = New-Object System.Text.UTF8Encoding($false)
$settings = [IO.File]::ReadAllText($settingsPath)
$localization = [IO.File]::ReadAllText($localizationPath)
$pubspec = [IO.File]::ReadAllText($pubspecPath)

# 1) App Settings: web gets w-1.0-beta; native builds get 1.0-beta.
$displayVersionPattern = "(?s)(tr\(context,\s*'Version'\).*?trailing:\s*Text\(\s*)'indev'"
$displayMatches = [regex]::Matches($settings, $displayVersionPattern)

if ($displayMatches.Count -eq 1) {
    $settings = [regex]::Replace(
        $settings,
        $displayVersionPattern,
        [System.Text.RegularExpressions.MatchEvaluator]{
            param($m)
            $m.Groups[1].Value + "kIsWeb ? 'w-1.0-beta' : '1.0-beta'"
        },
        1
    )
} elseif (-not $settings.Contains("kIsWeb ? 'w-1.0-beta' : '1.0-beta'")) {
    throw "Could not locate the current Version label ('indev') in settings_page.dart."
}

# 2) In-app patch notes header.
$headerPattern = "Text\('indev\s*·\s*\d{4}-\d{2}-\d{2}'"
$headerMatches = [regex]::Matches($settings, $headerPattern)

if ($headerMatches.Count -eq 1) {
    $settings = [regex]::Replace(
        $settings,
        $headerPattern,
        "Text(kIsWeb ? 'w-1.0-beta · 2026-12-13' : '1.0-beta · 2026-12-13'",
        1
    )
} elseif (
    -not $settings.Contains("w-1.0-beta · 2026-12-13") -and
    -not $settings.Contains("1.0-beta · 2026-12-13")
) {
    throw "Could not locate the current patch-notes version header in settings_page.dart."
}

# 3) Replace the old patch-note bullets with the 1.0-beta release notes.
$oldNotesPattern = "for\s*\(final note in \[\s*tr\(context,\s*'Bottom fade in Settings\.'\),\s*tr\(context,\s*'English and Greek interface\.'\),\s*tr\(context,\s*'Swipe right to return from Settings\.'\),\s*tr\(context,\s*'Patch notes available offline\.'\)\s*\]\)"

$newNotes = @"
for (final note in [
                    tr(context, 'Optional descriptions for lists and items.'),
                    tr(context, 'Edit and delete items with a long press.'),
                    tr(context, 'Search list names, item titles and descriptions.'),
                    tr(context, 'Local storage and JSON backup export.'),
                    tr(context, 'Installable web app with offline startup.'),
                    tr(context, 'English and Greek interface.'),
                    tr(context, 'Light and dark themes.'),
                    tr(context, 'Swipe right to return from Settings.'),
                    tr(context, 'Patch notes available offline.'),
                  ])
"@

$notesMatches = [regex]::Matches($settings, $oldNotesPattern)
if ($notesMatches.Count -eq 1) {
    $settings = [regex]::Replace($settings, $oldNotesPattern, $newNotes, 1)
} elseif (-not $settings.Contains("Optional descriptions for lists and items.")) {
    throw "Could not locate the existing patch-notes bullet list in settings_page.dart."
}

# 4) Add Greek translations for the new patch-note entries.
$translationEntries = @(
    "  'Optional descriptions for lists and items.': 'Προαιρετικές περιγραφές για λίστες και στοιχεία.',",
    "  'Edit and delete items with a long press.': 'Επεξεργαστείτε ή διαγράψτε στοιχεία με παρατεταμένο πάτημα.',",
    "  'Search list names, item titles and descriptions.': 'Αναζητήστε ονόματα λιστών, τίτλους και περιγραφές στοιχείων.',",
    "  'Local storage and JSON backup export.': 'Τοπική αποθήκευση και εξαγωγή αντιγράφου JSON.',",
    "  'Installable web app with offline startup.': 'Εγκαταστάσιμη web εφαρμογή με εκκίνηση χωρίς σύνδεση.',",
    "  'Light and dark themes.': 'Φωτεινό και σκούρο θέμα.',"
)

$missingEntries = @()
foreach ($entry in $translationEntries) {
    $key = $entry.Substring(0, $entry.IndexOf(':') + 1)
    if (-not $localization.Contains($key)) {
        $missingEntries += $entry
    }
}

if ($missingEntries.Count -gt 0) {
    $anchor = "  'Latest changes': 'Τελευταίες αλλαγές',"
    if (-not $localization.Contains($anchor)) {
        throw "Could not find the Latest changes translation anchor in localization.dart."
    }
    $insert = ($missingEntries -join "`r`n")
    $localization = $localization.Replace($anchor, $anchor + "`r`n" + $insert)
}

# 5) Use a valid Dart package version. The 'w-' prefix is a web-only UI label.
$pubspecVersionPattern = '(?m)^version:[ \t]*[^\r\n]*'
$pubspecVersionMatches = [regex]::Matches($pubspec, $pubspecVersionPattern)
if ($pubspecVersionMatches.Count -ne 1) {
    throw "Expected exactly one version: entry in pubspec.yaml."
}
$pubspec = [regex]::Replace($pubspec, $pubspecVersionPattern, 'version: 1.0.0-beta+1', 1)

# 6) Update the external change log without discarding its previous entries.
$releaseNotes = @"
PHIL'S LISTS — 1.0-beta (2026-12-13)
Web display version: w-1.0-beta
Other platforms: 1.0-beta

- Optional descriptions for lists and individual items.
- Edit and delete items by long-pressing an item.
- Search list names, item titles and descriptions.
- Local Sembast storage and JSON backup export.
- Installable web app with offline application-shell caching.
- English and Greek interface, with light and dark themes.
- Swipe-right navigation from Settings and in-app patch notes.

"@

$changes = ''
if (Test-Path -LiteralPath $changesPath) {
    $changes = [IO.File]::ReadAllText($changesPath)
}
if (-not $changes.Contains("PHIL'S LISTS — 1.0-beta")) {
    $changes = $releaseNotes + $changes
}

# Back up every file before changing it.
$backupDir = Join-Path $root ('.backup_web_beta_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Path $backupDir | Out-Null

foreach ($path in @($settingsPath, $localizationPath, $pubspecPath)) {
    Copy-Item -LiteralPath $path -Destination $backupDir
}
if (Test-Path -LiteralPath $changesPath) {
    Copy-Item -LiteralPath $changesPath -Destination $backupDir
}

[IO.File]::WriteAllText($settingsPath, $settings, $utf8)
[IO.File]::WriteAllText($localizationPath, $localization, $utf8)
[IO.File]::WriteAllText($pubspecPath, $pubspec, $utf8)
[IO.File]::WriteAllText($changesPath, $changes, $utf8)

Write-Host ''
Write-Host 'Phil''s Lists version updated.' -ForegroundColor Green
Write-Host 'Web:     w-1.0-beta'
Write-Host 'Native:  1.0-beta'
Write-Host 'pubspec: 1.0.0-beta+1'
Write-Host "Backup:  $backupDir"
Write-Host ''
Write-Host 'Next: flutter pub get; flutter analyze; then rebuild the web PWA.'

# Phil's Lists - optional list descriptions.
# Item descriptions already exist; this patch adds list descriptions and keeps
# them compatible with existing local data and JSON backups.
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
Set-Location -LiteralPath $root

if (-not (Test-Path -LiteralPath '.\pubspec.yaml')) {
    throw 'Extract this patch into the Flutter project root (the folder containing pubspec.yaml).'
}

$paths = @{
    Models      = '.\lib\models\list_models.dart'
    Home        = '.\lib\screens\home_page.dart'
    ListCard    = '.\lib\widgets\list_card.dart'
    Constants   = '.\lib\core\constants.dart'
    Localization= '.\lib\core\localization.dart'
    Search      = '.\lib\models\list_search.dart'
    Guide       = '.\lib\widgets\app_guide.dart'
}
foreach ($path in $paths.Values) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Required file not found: $path"
    }
}

function Find-MatchingBrace {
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

        if ($ch -eq [char]123) { $depth++ }
        elseif ($ch -eq [char]125) {
            $depth--
            if ($depth -eq 0) { return $i }
        }
    }

    throw 'Could not find a matching closing brace. No files have been changed.'
}

function Replace-ExactlyOnce {
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [Parameter(Mandatory = $true)][string]$Pattern,
        [Parameter(Mandatory = $true)][string]$Replacement,
        [Parameter(Mandatory = $true)][string]$FileName
    )
    $count = [regex]::Matches($Text, $Pattern).Count
    if ($count -ne 1) {
        throw "Expected exactly one patch anchor in $FileName, found $count. No files have been changed."
    }
    return [regex]::Replace($Text, $Pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $Replacement }, 1)
}

# Read all files first; all edits are made in memory before any write occurs.
$modelText = [IO.File]::ReadAllText((Join-Path $root $paths.Models))
$homePageText = [IO.File]::ReadAllText((Join-Path $root $paths.Home))
$listCardText = [IO.File]::ReadAllText((Join-Path $root $paths.ListCard))
$constantsText = [IO.File]::ReadAllText((Join-Path $root $paths.Constants))
$localizationText = [IO.File]::ReadAllText((Join-Path $root $paths.Localization))
$searchText = [IO.File]::ReadAllText((Join-Path $root $paths.Search))
$guideText = [IO.File]::ReadAllText((Join-Path $root $paths.Guide))

# 1) Backward-compatible item description decoding.
$modelText = Replace-ExactlyOnce -Text $modelText `
    -Pattern "description:\s*json\['description'\]\s*as\s*String," `
    -Replacement "description: json['description'] as String? ?? ''," `
    -FileName 'lib/models/list_models.dart (ListItem)'

# 2) Add description to MyList serialization. Older records default to an empty description.
$myListToken = 'class MyList {'
$myListStart = $modelText.IndexOf($myListToken, [StringComparison]::Ordinal)
if ($myListStart -lt 0) { throw 'Could not find class MyList in list_models.dart. No files have been changed.' }
$myListOpen = $myListStart + $myListToken.Length - 1
$myListClose = Find-MatchingBrace -Text $modelText -OpenIndex $myListOpen
$newMyListClass = @'
class MyList {
  final String id;
  String title;
  String description;
  final List<ListItem> items;

  MyList({
    String? id,
    required this.title,
    this.description = '',
    List<ListItem>? items,
  }) : id = id ?? _uuid.v4(),
       items = items ?? [];

  factory MyList.fromJson(Map<String, dynamic> json) => MyList(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        items: (json['items'] as List)
            .map((item) => ListItem.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'items': items.map((item) => item.toJson()).toList(),
      };
}
'@
$modelText = $modelText.Substring(0, $myListStart) + $newMyListClass + $modelText.Substring($myListClose + 1)

# 3) Add a description field to list creation/editing. Keep existing item editor unchanged.
$sectionStart = $homePageText.IndexOf('// CREATE LIST', [StringComparison]::Ordinal)
$sectionEnd = $homePageText.IndexOf('// DELETE LIST', [StringComparison]::Ordinal)
if ($sectionStart -lt 0 -or $sectionEnd -lt 0 -or $sectionEnd -le $sectionStart) {
    throw 'Could not locate the CREATE LIST / DELETE LIST section in home_page.dart. No files have been changed.'
}
$newListSection = @'
// CREATE LIST

  Future<void> addList() async {
    _searchFocusNode.unfocus();

    final result = await showListDialog();
    if (!mounted || result == null) return;

    final name = result['title']!;
    if (validateListName(name) != null) return;

    _searchController.clear();

    setState(() {
      lists.add(MyList(
        title: name,
        description: result['description'] ?? '',
      ));

      _selectedListId = null;
      _searchQuery = '';
      _searchVisible = false;
    });
    widget.onDataChanged();
  }

  // RESERVED LIST NAME VALIDATION

  String? validateListName(String? value) {
    final name = (value ?? '').trim().toLowerCase();

    if (name.isEmpty) {
      return tr(context, 'Enter a list name');
    }

    for (final prefix in reservedPrefixes) {
      if (name.startsWith(prefix)) {
        return greek(context)
            ? 'Το "$prefix" χρησιμοποιείται για αναζήτηση'
            : '"$prefix" is reserved for search';
      }
    }

    return null;
  }

  // CREATE / EDIT LIST DIALOG

  Future<Map<String, String>?> showListDialog({MyList? list}) {
    final formKey = GlobalKey<FormState>();
    String title = list?.title ?? '';
    String description = list?.description ?? '';
    final editing = list != null;

    return showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        final colors = AppColors.of(dialogContext);

        void submit() {
          if (formKey.currentState?.validate() != true) return;
          Navigator.pop(dialogContext, {
            'title': title.trim(),
            'description': description.trim(),
          });
        }

        return AlertDialog(
          title: Text(tr(context, editing ? 'Edit list' : 'New list')),
          scrollable: true,
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context, 'Title'),
                  style: TextStyle(
                    color: colors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: title,
                  autofocus: !editing,
                  maxLines: 1,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.singleLineFormatter,
                  ],
                  decoration: InputDecoration(
                    hintText: tr(context, 'Enter list name'),
                    errorMaxLines: 3,
                  ),
                  onChanged: (value) => title = value,
                  validator: validateListName,
                ),
                const SizedBox(height: 14),
                Text(
                  tr(context, 'List description'),
                  style: TextStyle(
                    color: colors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: description,
                  maxLength: maxListDescriptionLength,
                  minLines: 2,
                  maxLines: 3,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: tr(context, 'Optional list description'),
                  ),
                  style: const TextStyle(fontSize: 13),
                  onChanged: (value) => description = value,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr(context, 'Cancel')),
            ),
            FilledButton(
              onPressed: submit,
              child: Text(tr(context, editing ? 'Save' : 'Create')),
            ),
          ],
        );
      },
    );
  }

  // EDIT LIST DETAILS

  Future<void> renameList(MyList list) async {
    final result = await showListDialog(list: list);

    if (!mounted || result == null || !lists.contains(list)) return;

    final name = result['title']!;
    if (validateListName(name) != null) return;

    setState(() {
      list.title = name;
      list.description = result['description'] ?? '';

      if (!currentSearch.matchesList(list)) {
        _selectedListId = null;
      }
    });
    widget.onDataChanged();
  }

  
'@
$homePageText = $homePageText.Substring(0, $sectionStart) + $newListSection + $homePageText.Substring($sectionEnd)

# 4) Show a list description below its title, only when one has been entered.
$headerStart = $listCardText.IndexOf('Widget buildHeader() {', [StringComparison]::Ordinal)
if ($headerStart -lt 0) { throw 'Could not find buildHeader() in list_card.dart. No files have been changed.' }
$titleIndex = $listCardText.IndexOf('list.title,', $headerStart, [StringComparison]::Ordinal)
$gapToken = 'const SizedBox(height: 3),'
$gapIndex = if ($titleIndex -ge 0) { $listCardText.IndexOf($gapToken, $titleIndex, [StringComparison]::Ordinal) } else { -1 }
if ($gapIndex -lt 0) { throw 'Could not find the list-title spacing in list_card.dart. No files have been changed.' }
$listDescriptionWidget = @'
if (list.description.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  list.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.25,
                    color: colors.muted,
                  ),
                ),
              ],

              '@
$listCardText = $listCardText.Insert($gapIndex, $listDescriptionWidget)

# 5) Limit list descriptions and add Greek translations.
$constantsText = Replace-ExactlyOnce -Text $constantsText `
    -Pattern "(?m)^const int maxItemDescriptionLength = 45;\r?\n" `
    -Replacement "const int maxItemDescriptionLength = 45;`r`nconst int maxListDescriptionLength = 120;`r`n" `
    -FileName 'lib/core/constants.dart'

$localizationText = Replace-ExactlyOnce -Text $localizationText `
    -Pattern "(?m)^\s*'Optional description':[^\r\n]*\r?\n" `
    -Replacement "  'Optional description': 'Προαιρετική περιγραφή',`r`n  'Edit list': 'Επεξεργασία λίστας',`r`n  'List description': 'Περιγραφή λίστας',`r`n  'Optional list description': 'Προαιρετική περιγραφή λίστας',`r`n" `
    -FileName 'lib/core/localization.dart'

# 6) Default list search also matches the list description.
$searchText = Replace-ExactlyOnce -Text $searchText `
    -Pattern "return list\.title\.toLowerCase\(\)\.contains\(term\);" `
    -Replacement "return list.title.toLowerCase().contains(term) || list.description.toLowerCase().contains(term);" `
    -FileName 'lib/models/list_search.dart'

# 7) Update the in-app guide copy and its Greek translation.
$oldGuide = 'Press the search button to find lists by name. Use the commands below to search their contents.'
$newGuide = 'Press the search button to find lists by name or description. Use the commands below to search their contents.'
$guideText = Replace-ExactlyOnce -Text $guideText -Pattern [regex]::Escape($oldGuide) -Replacement $newGuide -FileName 'lib/widgets/app_guide.dart'
$localizationText = Replace-ExactlyOnce -Text $localizationText `
    -Pattern "(?m)^\s*'Press the search button to find lists by name\. Use the commands below to search their contents\.':[^\r\n]*\r?\n" `
    -Replacement "  'Press the search button to find lists by name or description. Use the commands below to search their contents.': 'Πατήστε την αναζήτηση για εύρεση λιστών με όνομα ή περιγραφή. Χρησιμοποιήστε τις παρακάτω εντολές για αναζήτηση περιεχομένου.',`r`n" `
    -FileName 'lib/core/localization.dart (guide translation)'

# Final sanity checks before writing.
if ($modelText -notmatch "String description;[\s\S]*'description': description") { throw 'Model validation failed. No files have been changed.' }
if ($homePageText -notmatch 'showListDialog\(\)' -or $homePageText -notmatch 'list\.description = result\[''description''\]') { throw 'Home page validation failed. No files have been changed.' }
if ($listCardText -notmatch 'list\.description\.trim\(\)\.isNotEmpty') { throw 'List card validation failed. No files have been changed.' }

# Create a backup of all existing files before applying the patch.
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$backupDir = Join-Path $root ".backup_list_descriptions_$stamp"
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
foreach ($key in $paths.Keys) {
    $source = Join-Path $root $paths[$key]
    $relative = $paths[$key].Substring(2)
    $destination = Join-Path $backupDir $relative
    $destinationDir = Split-Path -Parent $destination
    New-Item -ItemType Directory -Path $destinationDir -Force | Out-Null
    Copy-Item -LiteralPath $source -Destination $destination -Force
}

$testPath = '.\test\list_description_test.dart'
if (Test-Path -LiteralPath $testPath) {
    $testBackup = Join-Path $backupDir 'test\list_description_test.dart'
    New-Item -ItemType Directory -Path (Split-Path -Parent $testBackup) -Force | Out-Null
    Copy-Item -LiteralPath $testPath -Destination $testBackup -Force
}

$utf8 = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText((Join-Path $root $paths.Models), $modelText, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Home), $homePageText, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.ListCard), $listCardText, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Constants), $constantsText, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Localization), $localizationText, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Search), $searchText, $utf8)
[IO.File]::WriteAllText((Join-Path $root $paths.Guide), $guideText, $utf8)

New-Item -ItemType Directory -Path '.\test' -Force | Out-Null
$testContent = @'
import 'package:flutter_test/flutter_test.dart';
import 'package:my_list_app/models/list_models.dart';

void main() {
  test('list description survives JSON serialization', () {
    final list = MyList(
      id: 'list-1',
      title: 'Shopping',
      description: 'Things to buy this week',
      items: [
        ListItem(
          id: 'item-1',
          title: 'Milk',
          description: 'Two litres',
        ),
      ],
    );

    final restored = MyList.fromJson(list.toJson());

    expect(restored.id, 'list-1');
    expect(restored.title, 'Shopping');
    expect(restored.description, 'Things to buy this week');
    expect(restored.items.single.description, 'Two litres');
  });

  test('older saved lists without descriptions still load', () {
    final restored = MyList.fromJson({
      'id': 'old-list',
      'title': 'Old list',
      'items': [
        {'id': 'old-item', 'title': 'Old item'},
      ],
    });

    expect(restored.description, isEmpty);
    expect(restored.items.single.description, isEmpty);
  });
}
'@
[IO.File]::WriteAllText((Join-Path $root $testPath), $testContent, $utf8)

Write-Host ''
Write-Host 'Phil''s Lists: list descriptions added.' -ForegroundColor Green
Write-Host 'Item descriptions were already implemented and have been preserved.' -ForegroundColor Green
Write-Host 'List descriptions are saved locally, included in JSON backups, displayed on cards, and searchable.' -ForegroundColor Cyan
Write-Host "Backup created: $backupDir" -ForegroundColor Cyan
Write-Host 'Next: flutter analyze; flutter test; flutter run -d emulator-5554'

PHIL'S LISTS - ITEM AND LIST DESCRIPTIONS

This patch completes the two description tasks:
- Individual item descriptions already exist in the current app code. This patch preserves them and makes old JSON item records without a description load safely.
- Adds an optional description to each list. It can be entered when creating a list and edited together with its title from the existing list edit/rename action.

List descriptions:
- appear under the list title on the card (up to two lines)
- are saved in local storage through MyList.toJson()
- are included in JSON backups automatically
- are included in normal list search
- support older saved data and backups with no list description (defaults to empty)
- have a 120-character limit

INSTALL:
1. Extract this ZIP directly into the Flutter project root (the folder containing pubspec.yaml).
2. Open PowerShell in that folder.
3. Run:
   Set-ExecutionPolicy -Scope Process Bypass
   .\apply_list_descriptions.ps1
4. Then run:
   flutter analyze
   flutter test
   flutter run -d emulator-5554

The script creates a timestamped backup of every file it changes before writing.
It does not overwrite your project with an older full source tree and does not touch the fade-removal changes.

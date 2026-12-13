PHIL'S LISTS - REMOVE ALL FADE OVERLAYS
=======================================

This is a safe patch for your existing Flutter project. It edits your current
files in place instead of replacing them with older snapshots, so it preserves
other work already present in your D:\listapp project.

WHAT IT REMOVES
---------------
- Home screen ShaderMask fade over the list.
- BottomBlur overlay in Settings.
- ProgressiveFade overlay over the fifth-item preview in list cards.
- The fade-only constants and the now-unused scroll_edge_blur import (if present).

WHAT IT PRESERVES
-----------------
- Search and scrolling.
- The floating + button and 90px of bottom scroll clearance.
- Fifth-item preview and hidden-item indicator.
- Existing card, search, page, and splash animations unrelated to these overlays.
- Theme, language, data storage, backups, and patch notes.

INSTALL
-------
1. Extract this ZIP directly into D:\listapp (the folder containing pubspec.yaml).
2. Open PowerShell in D:\listapp.
3. Run:

   Set-ExecutionPolicy -Scope Process Bypass
   .\apply_no_fade.ps1

The script creates a timestamped .backup_no_fade_... folder before changing
files. If validation fails, it stops before writing any changes.

VERIFY
------
Run:

   flutter analyze
   flutter test
   flutter run -d emulator-5554

If you need to undo the patch, copy the files from the timestamped backup folder
back to their original paths.

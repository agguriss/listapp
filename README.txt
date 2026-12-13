Phil's Lists - Download Backup patch
Copy lib and test into the project root (D:\listapp). This replaces settings_page.dart based on Phase 1. If you have customized that file, merge instead.
Add these imports at the top of lib/main.dart:
import 'package:file_picker/file_picker.dart';
import 'data/backup_export.dart';
Run: flutter pub add file_picker:13.6.1
Run: flutter analyze
Run: flutter test test/backup_export_test.dart --reporter expanded
For PWA run: powershell -NoProfile -ExecutionPolicy Bypass -File .\build_pwa.ps1
Upload build/web to the existing Worker. Close all old PWA tabs/windows before reopening to activate the new worker.
No database changes, no restore feature. Browser controls download destination. Flutter SDK not available in the authoring environment; build and tests must be run locally.

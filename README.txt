PHIL'S LISTS - PWA INSTALLATION

1. Extract the contents directly into D:\listapp (next to pubspec.yaml).
   Replace the supplied files inside web/ when prompted. Keep lib/, test/,
   pubspec.yaml and any other existing project files. Stop flutter run first.
2. In PowerShell from D:\listapp run:
   powershell -NoProfile -ExecutionPolicy Bypass -File .\build_pwa.ps1
   This process-only policy option does not change Windows settings permanently.
   The script regenerates build\web and creates a release-specific service worker.
3. Open https://dash.cloudflare.com/ and create a free Pages Direct Upload project.
   Select Workers & Pages -> Create application -> Pages / Drag and drop files.
   Upload the build\web folder (NOT the source project or this patch zip).
   Use the production HTTPS address shown by Cloudflare.
4. On iPhone open the HTTPS address in Safari. Share -> Add to Home Screen ->
   Open as Web App (if shown) -> Add. Open the installed icon while online.
   Allow the offline cache to finish downloading before testing offline.
5. Create a test list. Close and reopen the installed app online, verify the list.
   Turn on Airplane Mode AND disable Wi-Fi if still enabled. Close and reopen the
   installed app, add an item, close and reopen again. Reconnect afterwards.
6. To update: build again with the same script and upload build\web as a new
   production deployment in the SAME Pages project. Open the app online, allow
   the new worker to download, then close all app windows/tabs and reopen.

Notes:
- IndexedDB is separate per origin and browser/app storage context. Data from
  localhost or the Windows app will not migrate automatically to this URL.
- The service worker caches release files only; Sembast continues to own the
  list database. iOS may clear stored website data, so do not treat this as a
  guaranteed backup. Initial installation and updates require internet.
- Cloud synchronization, account login and backup are not included in this patch.
- Free hosting is subject to Cloudflare's plan limits; the site itself is public
  by URL, but local list data is not uploaded by this patch. Never embed secrets.
- The offline cache is enabled by build_pwa.ps1, not ordinary flutter run.
- Custom fallback glyphs may still depend on the Flutter engine and fonts; test
  the actual iPhone including Greek text and emojis before relying on offline use.

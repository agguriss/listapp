import 'dart:async';
import 'dart:math' as deleteConfirmationMath;

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/backup_export.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'data/local_repository.dart';
import 'models/list_models.dart';
import 'platform/desktop_window_stub.dart'
    if (dart.library.io) 'platform/desktop_window_native.dart';

part 'core/constants.dart';
part 'core/localization.dart';
part 'core/theme.dart';
part 'core/smooth_scroll.dart';
part 'core/mobile_text_scaler.dart';
part 'models/list_search.dart';
part 'screens/app.dart';
part 'screens/settings_page.dart';
part 'screens/home_page.dart';
part 'widgets/splash_screen.dart';
part 'widgets/effects.dart';
part 'widgets/empty_states.dart';
part 'widgets/action_button.dart';
part 'widgets/list_card.dart';
part 'widgets/app_guide.dart';
part 'widgets/storage_status.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (isDesktop) {
    await configureDesktopWindow(windowSize, appName, splashBackground);
  }

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android)) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  runApp(const StorageBootstrap());
}

import 'package:flutter/material.dart';
import 'package:window_manager/legacy.dart';

Future<void> configureDesktopWindow(
  Size size,
  String title,
  Color background,
) async {
  await windowManager.ensureInitialized();

  final windowOptions = WindowOptions(
    size: size,
    minimumSize: size,
    maximumSize: size,
    center: true,
    title: title,
    backgroundColor: background,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.setResizable(false);
    await windowManager.setMaximizable(false);
    await windowManager.show();
    await windowManager.focus();
  });
}

// Small helpers for dealing with the OS: user directories, opening folders or URLs.

import 'dart:io';

import 'package:flutter/services.dart';

/// The user's home directory (Windows has no HOME, so USERPROFILE is used).
String get homeDir =>
    Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? '';

/// Opens a folder, file or http(s) URL with the system default program.
void openExternal(String target) {
  // Android has no xdg-open: ask the activity to fire an ACTION_VIEW intent,
  // which hands http(s) links to the user's browser.
  if (Platform.isAndroid) {
    const MethodChannel('yesplaymusic/window')
        .invokeMethod('openUrl', target)
        .ignore();
    return;
  }
  final (cmd, args) = Platform.isMacOS
      ? ('open', [target])
      : Platform.isWindows
      ? ('explorer', [target])
      : ('xdg-open', [target]);
  Process.start(cmd, args, mode: ProcessStartMode.detached).ignore();
}

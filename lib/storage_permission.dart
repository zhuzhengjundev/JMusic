import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('yesplaymusic/storage');

/// Asks for the audio read permission (READ_MEDIA_AUDIO on Android 13+) when it
/// is missing. Returns whether it is granted afterwards; always true off Android.
Future<bool> ensureAudioPermission() async {
  if (!Platform.isAndroid) return true;
  try {
    return await _channel.invokeMethod<bool>('requestAudioPermission') ?? false;
  } on PlatformException {
    return false;
  }
}

/// Asks for the notification permission the playback notification needs on
/// Android 13+, so the media controls can show on the lock screen and status bar.
Future<void> ensureNotificationPermission() async {
  if (!Platform.isAndroid) return;
  try {
    await _channel.invokeMethod<bool>('requestNotificationPermission');
  } on PlatformException {
    // Denied or unsupported: playback still works, the notification just hides
  }
}

/// Whether non-audio files next to the songs (cover.jpg, .lrc) can be read.
/// Always true off Android and before Android 11, where the read permission
/// already covers them.
Future<bool> hasAllFilesAccess() async {
  if (!Platform.isAndroid) return true;
  try {
    return await _channel.invokeMethod<bool>('hasAllFiles') ?? false;
  } on PlatformException {
    return false;
  }
}

/// Opens the system "All files access" screen and reports the result once the
/// user comes back. Songs still scan without it, but folder covers and .lrc
/// sidecar lyrics can't be read.
Future<bool> requestAllFilesAccess() async {
  if (!Platform.isAndroid) return true;
  try {
    return await _channel.invokeMethod<bool>('requestAllFiles') ?? false;
  } on PlatformException {
    return false;
  }
}

import 'dart:io';

import 'package:flutter/services.dart';

/// The spectrum of the sound Android is playing, for the beat bars on the phone
/// player.
///
/// Android only hands out the audio through the system Visualizer, which needs
/// the microphone permission; [attach] asks for it once. Without the permission
/// — or on devices that return silence — [levels] stays null and the bars keep
/// their simulated groove.
class PhoneSpectrum {
  PhoneSpectrum._();

  static final instance = PhoneSpectrum._();

  static const _channel = MethodChannel('yesplaymusic/spectrum');

  /// Band levels, low frequency first; null when there is no real spectrum.
  List<double>? _levels;

  bool _active = false;
  bool _attaching = false;

  /// Permission was refused or the capture turned out silent: never ask again
  /// during this run, so the bars just stay simulated.
  bool _failed = !Platform.isAndroid;

  /// Band levels to drive the bars, or null when they have to be simulated.
  List<double>? get levels => _levels;

  /// Starts the capture, asking for the microphone permission the first time.
  /// Safe to call whenever the bars start; does nothing when already running.
  Future<void> attach() async {
    if (_failed || _active || _attaching) return;
    _attaching = true;
    try {
      _channel.setMethodCallHandler(_onCall);
      final granted =
          await _channel.invokeMethod<bool>('requestPermission') ?? false;
      if (!granted) {
        _failed = true;
        _channel.setMethodCallHandler(null);
        return;
      }
      _active = await _channel.invokeMethod<bool>('start') ?? false;
      if (!_active) {
        _failed = true;
        _channel.setMethodCallHandler(null);
      }
    } on PlatformException {
      _failed = true;
      _channel.setMethodCallHandler(null);
    } finally {
      _attaching = false;
    }
  }

  /// Stops the capture (paused, or the bars are gone). A later [attach] starts
  /// it again without asking for the permission.
  void detach() {
    _levels = null;
    if (!_active) return;
    _active = false;
    _channel.setMethodCallHandler(null);
    _channel.invokeMethod<void>('stop').catchError((Object _) {});
  }

  /// The capture keeps coming back silent (some ROMs refuse the global session),
  /// so the bars fall back to their simulated groove for the rest of the run.
  void giveUp() {
    if (_failed) return;
    _failed = true;
    detach();
  }

  Future<void> _onCall(MethodCall call) async {
    if (call.method != 'bands') return;
    final raw = call.arguments;
    if (raw is! List || raw.isEmpty) return;
    _levels = [
      for (final v in raw)
        if (v is num) v.toDouble().clamp(0.0, 1.0) else 0.0,
    ];
  }
}

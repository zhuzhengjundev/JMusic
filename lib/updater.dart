// Update checks.
//
// Official macOS / Windows releases (built with --dart-define=YPM_SPARKLE=true) use
// Sparkle / WinSparkle: periodic background checks, with download, signature verification, install and relaunch in system dialogs.
// Otherwise check the latest Release on GitHub: a newer version is offered on launch and
// in Settings → About, where the APK is downloaded and handed to the system installer.

import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:auto_updater/auto_updater.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'l10n/l10n.dart';
import 'net/proxy.dart';
import 'state.dart';
import 'system.dart';
import 'version.dart';

const _repo = 'zhuzhengjundev/JMusic';
const _sparkle = bool.fromEnvironment('YPM_SPARKLE');

/// Android opens the downloaded package through this channel; see installApk in MainActivity.
const _installChannel = MethodChannel('yesplaymusic/window');

/// Intel and Windows ARM64 use separate feeds; Apple Silicon and Windows x64
/// keep the existing feed URLs for compatibility with already installed apps.
String appcastFileName(Abi abi) => switch (abi) {
  Abi.macosX64 => 'appcast-macos-x64.xml',
  Abi.macosArm64 => 'appcast-macos.xml',
  Abi.windowsArm64 => 'appcast-windows-arm64.xml',
  _ => 'appcast-windows.xml',
};

class Updater extends ChangeNotifier {
  Updater._();
  static final instance = Updater._();

  static const repoPage = 'https://github.com/$_repo';
  static const releasesPage = 'https://github.com/$_repo/releases';

  /// Auto-update with Sparkle / WinSparkle.
  bool get native => _sparkle && (Platform.isMacOS || Platform.isWindows);

  /// Automatically check for updates (can be turned off in Settings).
  bool autoCheck = true;

  /// The newer version found and its download page; null when there's no update.
  String? latest;
  String? latestPage;

  /// Direct link to the release APK of [latest], when the release ships one.
  String? latestApk;

  /// The version the user asked not to be reminded about; a newer release still prompts.
  String? skipVersion;

  bool checking = false;

  /// Progress of the APK download, 0–1, while [downloading].
  bool downloading = false;
  double progress = 0;

  /// Result of the last manual check, shown on the settings page.
  String _statusKind = '';
  String _statusVer = '';

  String statusText(AppLocalizations l) => switch (_statusKind) {
    'checking' => l.aboutChecking,
    'new' => l.updaterNewVersion(_statusVer),
    'upToDate' => l.updaterUpToDate,
    'failed' => l.updaterCheckFailed,
    'saveFailed' => l.updaterInstallFailed,
    _ => '',
  };

  Timer? _timer;

  static String get _file => p.join(AppState.supportDir(), 'updater.json');

  Future<void> start() async {
    try {
      final j = jsonDecode(await File(_file).readAsString());
      if (j is Map) {
        if (j['autoCheck'] is bool) autoCheck = j['autoCheck'] as bool;
        if (j['skipVersion'] is String) {
          skipVersion = j['skipVersion'] as String;
        }
      }
    } catch (_) {}
    if (native) {
      await autoUpdater.setFeedURL(
        'https://github.com/$_repo/releases/latest/download/${appcastFileName(Abi.current())}',
      );
      await autoUpdater.setScheduledCheckInterval(autoCheck ? 86400 : 0);
      if (autoCheck) await autoUpdater.checkForUpdates(inBackground: true);
      return;
    }
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!autoCheck) return;
    // Check shortly after launch (the prompt waits for the first frame), then once a day
    _timer = Timer(const Duration(seconds: 3), () {
      check();
      _timer = Timer.periodic(const Duration(days: 1), (_) => check());
    });
  }

  Future<void> _save() async {
    try {
      await File(_file).writeAsString(
        jsonEncode({
          'autoCheck': autoCheck,
          if (skipVersion != null) 'skipVersion': skipVersion,
        }),
      );
    } catch (_) {}
  }

  Future<void> setAutoCheck(bool on) async {
    autoCheck = on;
    notifyListeners();
    await _save();
    if (native) {
      await autoUpdater.setScheduledCheckInterval(on ? 86400 : 0);
    } else {
      _schedule();
    }
  }

  /// Stops offering [latest] on launch; a newer release prompts again.
  Future<void> skipThisVersion() async {
    skipVersion = latest;
    await _save();
    notifyListeners();
  }

  /// Checks for updates. Returns true when a newer release exists, false when
  /// up to date and null when the check failed or a native updater took over.
  /// [manual] means the user clicked "Check for updates".
  Future<bool?> check({bool manual = false}) async {
    if (native) {
      await autoUpdater.checkForUpdates(inBackground: !manual);
      return null;
    }
    if (checking) return null;
    checking = true;
    if (manual) _statusKind = 'checking';
    notifyListeners();
    try {
      final r = await _latestRelease();
      if (r != null && compareVersions(r.$1, appVersion) > 0) {
        latest = r.$1;
        latestPage = r.$2;
        latestApk = r.$3;
        _statusKind = 'new';
        _statusVer = r.$1;
        return true;
      }
      latest = latestPage = latestApk = null;
      _statusKind = 'upToDate';
      return false;
    } catch (e) {
      _statusKind = 'failed';
      debugPrint('updater: $e');
      return null;
    } finally {
      checking = false;
      notifyListeners();
    }
  }

  /// Downloads the release APK of [latest] and asks the system to install it.
  Future<bool> downloadAndInstall() async {
    final url = latestApk;
    if (url == null || downloading) return false;
    downloading = true;
    progress = 0;
    notifyListeners();
    final proxy = systemProxy();
    final http = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'YesPlayMusic/$appVersion';
    if (proxy != null) http.findProxy = proxy.findProxy;
    File? file;
    try {
      final dir = await getTemporaryDirectory();
      file = File(p.join(dir.path, 'jmusic-${latest ?? 'update'}.apk'));
      final req = await http.getUrl(Uri.parse(url));
      final res = await req.close();
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      final total = res.contentLength;
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in res) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          final next = (received / total).clamp(0.0, 1.0);
          // Repaint only when the ring visibly moves
          if (next - progress >= 0.01 || next >= 1) {
            progress = next;
            notifyListeners();
          }
        }
      }
      await sink.close();
      final installed =
          await _installChannel.invokeMethod<bool>('installApk', file.path) ??
          false;
      if (!installed) {
        _statusKind = 'saveFailed';
        return false;
      }
      return true;
    } catch (e) {
      _statusKind = 'saveFailed';
      debugPrint('updater: $e');
      try {
        await file?.delete();
      } catch (_) {}
      return false;
    } finally {
      downloading = false;
      http.close(force: true);
      notifyListeners();
    }
  }

  /// Opens the download page for the new version (or all versions).
  void openDownload() => openExternal(latestPage ?? releasesPage);

  /// The latest stable release on GitHub: (version, page, APK link).
  static Future<(String, String, String?)?> _latestRelease() async {
    final proxy = systemProxy();
    final http = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'YesPlayMusic/$appVersion';
    if (proxy != null) http.findProxy = proxy.findProxy;
    try {
      final req = await http.getUrl(
        Uri.parse('https://api.github.com/repos/$_repo/releases/latest'),
      );
      req.headers.set('Accept', 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 30));
      if (res.statusCode == 404) return null; // never released yet
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      final j = jsonDecode(
        await res
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 30)),
      ) as Map;
      final tag = '${j['tag_name'] ?? ''}';
      if (tag.isEmpty) return null;
      String? apk;
      for (final a in (j['assets'] as List?) ?? const []) {
        if (a is Map && '${a['name'] ?? ''}'.endsWith('.apk')) {
          apk = '${a['browser_download_url'] ?? ''}';
          if (apk.isNotEmpty) break;
          apk = null;
        }
      }
      return (
        tag.replaceFirst(RegExp(r'^v'), ''),
        '${j['html_url'] ?? releasesPage}',
        apk,
      );
    } finally {
      http.close(force: true);
    }
  }
}

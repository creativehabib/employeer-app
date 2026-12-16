import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../domain/models/app_update_info.dart';

enum UpdateLaunchMode {
  apkInstaller,
  openedBrowser,
  noUrl,
  failed,
}

class UpdateLaunchResult {
  const UpdateLaunchResult({
    required this.mode,
    this.errorMessage,
  });

  final UpdateLaunchMode mode;
  final String? errorMessage;
}

class AppUpdateService {
  AppUpdateService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.employeer_app/updater');

  static final ValueNotifier<double?> downloadProgress =
      ValueNotifier<double?>(null);

  static bool _handlerRegistered = false;

  static void _ensureHandler() {
    if (_handlerRegistered) return;
    _handlerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onDownloadProgress') {
        final val = (call.arguments as num?)?.toDouble();
        downloadProgress.value = val;
      }
    });
  }

  /// Syncs AppUpdateInfo with the real installed Android versionName & versionCode.
  static Future<void> initInstalledVersion() async {
    _ensureHandler();
    try {
      final info = await _channel.invokeMapMethod<String, dynamic>(
        'getAppVersionInfo',
      );
      if (info != null) {
        final version = info['version'] as String?;
        final build = (info['build'] as num?)?.toInt();
        if (version != null && build != null) {
          AppUpdateInfo.setInstalledVersion(version, build);
        }
      }
    } on MissingPluginException {
      // Safe no-op in tests/non-Android targets.
    } catch (_) {}
  }

  /// Opens Android gallery / photo picker and returns a Base64 JPEG string
  /// (resized up to 800px for smooth cropping), or null if cancelled.
  static Future<String?> pickProfileImageBase64() async {
    _ensureHandler();
    try {
      return await _channel.invokeMethod<String>('pickProfileImage');
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Compresses cropped RGBA/PNG image bytes into a compact 240x240 JPEG Base64 string.
  static Future<String?> compressImageBytesToBase64(Uint8List bytes) async {
    _ensureHandler();
    try {
      return await _channel.invokeMethod<String>('compressImageBytes', {
        'bytes': bytes,
      });
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Displays an Android status-bar notification when a new update arrives.
  static Future<void> showSystemNotification({
    required String title,
    required String body,
  }) async {
    _ensureHandler();
    try {
      await _channel.invokeMethod<bool>('showUpdateNotification', {
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      // Safe no-op in tests or unsupported platforms.
    } catch (_) {}
  }

  /// Downloads and launches the APK installer for direct `.apk` URLs (such as
  /// Firebase Storage / Hosting / GitHub Releases), or opens external URLs in
  /// the browser.
  static Future<UpdateLaunchResult> startUpdate(String rawUrl) async {
    final url = rawUrl.trim();
    if (url.isEmpty) {
      return const UpdateLaunchResult(mode: UpdateLaunchMode.noUrl);
    }

    _ensureHandler();
    downloadProgress.value = 0.0;
    try {
      final mode = await _channel.invokeMethod<String>('startUpdate', {
        'url': url,
      });
      downloadProgress.value = null;
      if (mode == 'apk_installer') {
        return const UpdateLaunchResult(mode: UpdateLaunchMode.apkInstaller);
      }
      return const UpdateLaunchResult(mode: UpdateLaunchMode.openedBrowser);
    } on MissingPluginException {
      downloadProgress.value = null;
      return const UpdateLaunchResult(mode: UpdateLaunchMode.openedBrowser);
    } on PlatformException catch (e) {
      downloadProgress.value = null;
      return UpdateLaunchResult(
        mode: UpdateLaunchMode.failed,
        errorMessage: e.message ?? e.code,
      );
    } catch (e) {
      downloadProgress.value = null;
      return UpdateLaunchResult(
        mode: UpdateLaunchMode.failed,
        errorMessage: e.toString(),
      );
    }
  }
}

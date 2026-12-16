import 'package:flutter/material.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

Future<void> showAppUpdateDialog(
  BuildContext context, {
  required AppUpdateInfo info,
  required LanguageController lang,
  bool isAdminPreview = false,
}) {
  final enforceLock = info.isForceUpdate && !isAdminPreview;
  return showDialog<void>(
    context: context,
    barrierDismissible: !enforceLock,
    builder: (_) => _AppUpdateDialog(
      info: info,
      lang: lang,
      enforceLock: enforceLock,
      isAdminPreview: isAdminPreview,
    ),
  );
}

class _AppUpdateDialog extends StatefulWidget {
  const _AppUpdateDialog({
    required this.info,
    required this.lang,
    required this.enforceLock,
    required this.isAdminPreview,
  });

  final AppUpdateInfo info;
  final LanguageController lang;
  final bool enforceLock;
  final bool isAdminPreview;

  @override
  State<_AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<_AppUpdateDialog> {
  bool _busy = false;
  String? _statusMessage;

  Future<void> _handleUpdate() async {
    final lang = widget.lang;
    if (widget.info.updateUrl.trim().isEmpty) {
      setState(() {
        _statusMessage = lang.tr(
          'No APK download URL configured by Admin yet.',
          'অ্যাডমিন প্যানেল থেকে এখনো কোনো APK ডাউনলোড লিংক দেওয়া হয়নি।',
        );
      });
      return;
    }

    setState(() {
      _busy = true;
      _statusMessage = null;
    });

    final res = await AppUpdateService.startUpdate(widget.info.updateUrl);
    if (!mounted) return;

    setState(() => _busy = false);
    switch (res.mode) {
      case UpdateLaunchMode.apkInstaller:
        if (!widget.enforceLock) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              lang.tr(
                'APK downloaded — confirm Install/Update on your phone.',
                'নতুন APK ডাউনলোড হয়েছে — ইনস্টল/আপডেট কনফার্ম করুন।',
              ),
            ),
          ),
        );
      case UpdateLaunchMode.openedBrowser:
        if (!widget.enforceLock) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              lang.tr(
                'Opening update download link...',
                'আপডেট ডাউনলোড লিংক খোলা হচ্ছে...',
              ),
            ),
          ),
        );
      case UpdateLaunchMode.noUrl:
        setState(() {
          _statusMessage = lang.tr(
            'Update URL is empty.',
            'আপডেট লিংক খালি রয়েছে।',
          );
        });
      case UpdateLaunchMode.failed:
        setState(() {
          _statusMessage = lang.tr(
            'Download failed: ${res.errorMessage ?? 'Unknown error'}',
            'ডাউনলোড ব্যর্থ হয়েছে: ${res.errorMessage ?? 'অজানা ত্রুটি'}',
          );
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final info = widget.info;
    return PopScope(
      canPop: !widget.enforceLock && !_busy,
      child: AlertDialog(
        icon: Icon(
          info.isForceUpdate
              ? Icons.warning_amber_rounded
              : Icons.system_update_rounded,
          color: info.isForceUpdate ? AppTheme.dangerRed : AppTheme.accentGold,
          size: 38,
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: Text(info.titleBn, textAlign: TextAlign.center)),
          ],
        ),
        content: ValueListenableBuilder<double?>(
          valueListenable: AppUpdateService.downloadProgress,
          builder: (context, progress, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${lang.tr('Current', 'বর্তমান')}: v${AppUpdateInfo.currentAppVersion} → ${lang.tr('Latest', 'নতুন')}: v${info.latestVersion}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (info.isForceUpdate)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerRed.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          lang.tr('Mandatory', 'বাধ্যতামূলক'),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.dangerRed,
                          ),
                        ),
                      ),
                  ],
                ),
                if (info.releaseNotesBn.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(info.releaseNotesBn),
                ],
                if (widget.isAdminPreview && info.isForceUpdate) ...[
                  const SizedBox(height: 8),
                  Text(
                    lang.tr(
                      'Admin preview: normal users cannot dismiss this dialog.',
                      'অ্যাডমিন প্রিভিউ: সাধারণ ইউজাররা এই বাধ্যতামূলক আপডেট এড়িয়ে যেতে পারবেন না।',
                    ),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.dangerRed,
                    ),
                  ),
                ],
                if (_busy) ...[
                  const SizedBox(height: 14),
                  LinearProgressIndicator(value: progress),
                  const SizedBox(height: 6),
                  Text(
                    progress != null
                        ? '${lang.tr('Downloading APK...', 'APK ডাউনলোড হচ্ছে...')} ${(progress * 100).round()}%'
                        : lang.tr('Downloading APK...', 'APK ডাউনলোড হচ্ছে...'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
                if (_statusMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _statusMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.dangerRed,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        actions: [
          if (!widget.enforceLock && !_busy)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                widget.isAdminPreview && info.isForceUpdate
                    ? lang.tr('Close Preview', 'প্রিভিউ বন্ধ')
                    : lang.tr('Later', 'পরে'),
              ),
            ),
          FilledButton.icon(
            onPressed: _busy ? null : _handleUpdate,
            icon: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded),
            label: Text(
              _busy
                  ? lang.tr('Updating...', 'আপডেট হচ্ছে...')
                  : lang.tr('Update Now', 'আপডেট করুন'),
            ),
          ),
        ],
      ),
    );
  }
}

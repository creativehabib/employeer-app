import 'package:flutter/material.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/language_toggle_button.dart';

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

/// Full-screen non-bypassable lock screen shown when a mandatory update is active.
class MandatoryUpdateScreen extends StatelessWidget {
  const MandatoryUpdateScreen({
    super.key,
    required this.info,
    required this.lang,
    required this.onRecheck,
    required this.onSignOut,
  });

  final AppUpdateInfo info;
  final LanguageController lang;
  final Future<void> Function() onRecheck;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(lang.tr('Update Required', 'আপডেট প্রয়োজন')),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: LanguageToggleButton(controller: lang),
            ),
            TextButton.icon(
              onPressed: onSignOut,
              icon: const Icon(Icons.logout_rounded),
              label: Text(lang.tr('Sign Out', 'লগআউট')),
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: _AppUpdateCardContent(
                  info: info,
                  lang: lang,
                  enforceLock: true,
                  isAdminPreview: false,
                  onRecheck: onRecheck,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppUpdateDialog extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !enforceLock,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: _AppUpdateCardContent(
          info: info,
          lang: lang,
          enforceLock: enforceLock,
          isAdminPreview: isAdminPreview,
        ),
      ),
    );
  }
}

class _AppUpdateCardContent extends StatefulWidget {
  const _AppUpdateCardContent({
    required this.info,
    required this.lang,
    required this.enforceLock,
    required this.isAdminPreview,
    this.onRecheck,
  });

  final AppUpdateInfo info;
  final LanguageController lang;
  final bool enforceLock;
  final bool isAdminPreview;
  final Future<void> Function()? onRecheck;

  @override
  State<_AppUpdateCardContent> createState() => _AppUpdateCardContentState();
}

class _AppUpdateCardContentState extends State<_AppUpdateCardContent> {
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
        if (!widget.enforceLock && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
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
        if (!widget.enforceLock && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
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
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isForce = info.isForceUpdate;
    final tokens = context.tokens;
    final headerColor = isForce ? tokens.deep : cs.primary;
    final accentColor = cs.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          color: headerColor,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isForce
                      ? Icons.system_update_rounded
                      : Icons.rocket_launch_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isForce
                            ? tokens.warning.withValues(alpha: 0.95)
                            : Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isForce
                            ? lang.tr('MANDATORY UPDATE', 'বাধ্যতামূলক আপডেট')
                            : lang.tr(
                                'NEW VERSION AVAILABLE',
                                'নতুন আপডেট উপলব্ধ',
                              ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      info.titleBn,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: ValueListenableBuilder<double?>(
              valueListenable: AppUpdateService.downloadProgress,
              builder: (context, progress, _) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.enforceLock) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tokens.warningSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: tokens.warning.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: tokens.warning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                lang.tr(
                                  'Please update the app to continue. You cannot use any features until you install the latest version.',
                                  'অনুগ্রহ করে অ্যাপটি আপডেট করুন। নতুন ভার্সন ইনস্টল না করা পর্যন্ত আপনি অ্যাপের কোনো কাজ করতে পারবেন না।',
                                ),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isDark
                                      ? Colors.white
                                      : tokens.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.14 : 0.07,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.tr('Current', 'বর্তমান'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'v${AppUpdateInfo.currentAppVersion}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: accentColor,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  lang.tr('Latest', 'নতুন ভার্সন'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'v${info.latestVersion} (#${info.latestBuild})',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (info.releaseNotesBn.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(
                            alpha: isDark ? 0.35 : 0.55,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 15,
                                  color: accentColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  lang.tr("What's New", 'নতুন যা যুক্ত হয়েছে'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: accentColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              info.releaseNotesBn,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (widget.isAdminPreview && info.isForceUpdate) ...[
                      const SizedBox(height: 10),
                      Text(
                        lang.tr(
                          'Admin preview: normal users cannot bypass this update.',
                          'অ্যাডমিন প্রিভিউ: সাধারণ ইউজাররা এই বাধ্যতামূলক আপডেট ছাড়া অ্যাপ ব্যবহার করতে পারবেন না।',
                        ),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.dangerRed,
                        ),
                      ),
                    ],
                    if (_busy) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  lang.tr(
                                    'Downloading APK...',
                                    'APK ডাউনলোড হচ্ছে...',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (progress != null)
                                  Text(
                                    '${(progress * 100).round()}%',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: accentColor,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 7,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerRed.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppTheme.dangerRed.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: AppTheme.dangerRed,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusMessage!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.dangerRed,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        if (!widget.enforceLock && !_busy) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                widget.isAdminPreview && info.isForceUpdate
                                    ? lang.tr('Close Preview', 'বন্ধ করুন')
                                    : lang.tr('Later', 'পরে'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ] else if (widget.onRecheck != null && !_busy) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: widget.onRecheck,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(
                                lang.tr('Recheck', 'যাচাই'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: _busy ? null : _handleUpdate,
                            icon: _busy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.download_rounded, size: 18),
                            label: Text(
                              _busy
                                  ? lang.tr(
                                      'Downloading...',
                                      'ডাউনলোড হচ্ছে...',
                                    )
                                  : lang.tr('Update Now', 'এখনই আপডেট করুন'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

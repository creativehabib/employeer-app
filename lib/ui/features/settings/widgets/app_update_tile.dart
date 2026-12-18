import 'package:flutter/material.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

class AppUpdateTile extends StatefulWidget {
  const AppUpdateTile({
    super.key,
    required this.updateInfo,
    required this.hasUpdate,
    required this.lang,
    required this.onCheckUpdates,
    required this.onOpenUpdateDialog,
  });

  final AppUpdateInfo? updateInfo;
  final bool hasUpdate;
  final LanguageController lang;
  final Future<AppUpdateInfo?> Function() onCheckUpdates;
  final VoidCallback? onOpenUpdateDialog;

  @override
  State<AppUpdateTile> createState() => _AppUpdateTileState();
}

class _AppUpdateTileState extends State<AppUpdateTile> {
  bool _isChecking = false;
  String? _errorText;

  Future<void> _handleCheck() async {
    if (_isChecking) return;
    final lang = widget.lang;
    setState(() {
      _isChecking = true;
      _errorText = null;
    });

    try {
      final latest = await widget.onCheckUpdates();
      if (!mounted) return;
      setState(() => _isChecking = false);
      final msg = (latest != null && latest.isUpdateAvailable)
          ? lang.tr(
              'New version v${latest.latestVersion} available!',
              'নতুন ভার্সন v${latest.latestVersion} পাওয়া গেছে!',
            )
          : lang.tr(
              'You are using the latest version.',
              'আপনি সর্বশেষ ভার্সনটিই ব্যবহার করছেন।',
            );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg)),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isChecking = false;
        _errorText = lang.tr(
          'Could not check for updates right now.',
          'এই মুহূর্তে আপডেট যাচাই করা যায়নি।',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : AppTheme.inkDark;
    final secondaryText = isDark ? Colors.white60 : AppTheme.mutedSlate;

    final hasUpdate = widget.hasUpdate && widget.updateInfo != null;
    final hasError = _errorText != null;

    final IconData leadingIcon;
    final Color accentColor;
    final String titleText;
    final String subtitleText;
    final String statusLabel;

    if (_isChecking) {
      leadingIcon = Icons.sync_rounded;
      accentColor = cs.primary;
      titleText = lang.tr('Checking for Updates', 'আপডেট যাচাই করা হচ্ছে');
      subtitleText = lang.tr(
        'Installed: v${AppUpdateInfo.currentAppVersion} (Build ${AppUpdateInfo.currentAppBuild})',
        'ইনস্টলকৃত: v${AppUpdateInfo.currentAppVersion} (বিল্ড ${AppUpdateInfo.currentAppBuild})',
      );
      statusLabel = lang.tr('Checking', 'চলছে');
    } else if (hasError) {
      leadingIcon = Icons.error_outline_rounded;
      accentColor = cs.error;
      titleText = lang.tr('Update Check Failed', 'আপডেট যাচাই ব্যর্থ');
      subtitleText = _errorText!;
      statusLabel = lang.tr('Error', 'ত্রুটি');
    } else if (hasUpdate) {
      leadingIcon = Icons.system_update_outlined;
      accentColor = AppTheme.warningAmber;
      titleText = widget.updateInfo!.titleBn.isNotEmpty
          ? widget.updateInfo!.titleBn
          : lang.tr('Update Available', 'নতুন আপডেট পাওয়া গেছে');
      subtitleText =
          '${lang.tr('Installed', 'বর্তমান')}: v${AppUpdateInfo.currentAppVersion} → ${lang.tr('New', 'নতুন')}: v${widget.updateInfo!.latestVersion}';
      statusLabel = lang.tr('Update Ready', 'আপডেট প্রস্তুত');
    } else {
      leadingIcon = Icons.verified_outlined;
      accentColor = AppTheme.successGreen;
      titleText = lang.tr('App Version & Updates', 'অ্যাপ ভার্সন ও আপডেট');
      subtitleText =
          '${lang.tr('Up to date', 'সর্বশেষ ভার্সন')} • v${AppUpdateInfo.currentAppVersion} (${AppUpdateInfo.currentAppBuild})';
      statusLabel = lang.tr('Latest', 'সর্বশেষ');
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: hasUpdate ? widget.onOpenUpdateDialog : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(leadingIcon, color: accentColor, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          titleText,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(
                              alpha: isDark ? 0.2 : 0.13,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: hasUpdate
                                  ? const Color(0xFFB45309)
                                  : accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitleText,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: hasError ? cs.error : secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: TextButton(
                  onPressed: _isChecking ? null : _handleCheck,
                  child: _isChecking
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: cs.primary,
                          ),
                        )
                      : Text(
                          hasError
                              ? lang.tr('Retry', 'পুনঃচেষ্টা')
                              : lang.tr('Check', 'যাচাই'),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

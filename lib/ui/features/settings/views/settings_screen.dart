import 'package:flutter/material.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/app_update_dialog.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.themeController,
    required this.languageController,
    required this.employeeViewModel,
    required this.onOpenProfileSetup,
    required this.onSignOut,
  });

  final ThemeController themeController;
  final LanguageController languageController;
  final EmployeeViewModel employeeViewModel;
  final VoidCallback onOpenProfileSetup;
  final VoidCallback onSignOut;

  void _showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        themeController,
        languageController,
        employeeViewModel,
      ]),
      builder: (context, _) {
        final lang = languageController;
        final bn = lang.isBn;
        final updateInfo = employeeViewModel.appUpdateInfo;
        final hasUpdate = employeeViewModel.hasAppUpdate;

        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('Settings & Preferences', 'সেটিংস ও কাস্টমাইজেশন')),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _sectionTitle(
                context,
                lang.tr('Appearance & Theme', 'অ্যাপিয়ারেন্স ও থিম'),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.tr('Display Mode', 'ডিসপ্লে মোড'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<ThemeMode>(
                        segments: [
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text(lang.tr('Light', 'লাইট')),
                            icon: const Icon(Icons.light_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text(lang.tr('Dark', 'ডার্ক')),
                            icon: const Icon(Icons.dark_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text(lang.tr('System', 'সিস্টেম')),
                            icon: const Icon(Icons.brightness_auto_outlined),
                          ),
                        ],
                        selected: {themeController.themeMode},
                        onSelectionChanged: (sel) async {
                          final mode = sel.first;
                          await themeController.setThemeMode(mode);
                          if (!context.mounted) return;
                          final label = switch (mode) {
                            ThemeMode.light => lang.tr('Light Mode enabled', 'লাইট মোড চালু হয়েছে'),
                            ThemeMode.dark => lang.tr('Dark Mode enabled', 'ডার্ক মোড চালু হয়েছে'),
                            ThemeMode.system => lang.tr('System Theme enabled', 'সিস্টেম থিম চালু হয়েছে'),
                          };
                          _showToast(context, label);
                        },
                      ),
                      const SizedBox(height: 18),
                      Text(
                        lang.tr('Accent Color Theme', 'কালার থিম নির্বাচন'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: AppColorPreset.values.map((preset) {
                          final selected =
                              themeController.colorPreset == preset;
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () async {
                              await themeController.setColorPreset(preset);
                              if (!context.mounted) return;
                              _showToast(
                                context,
                                lang.tr(
                                  'Theme color set to ${preset.labelEn}',
                                  'থিমের রঙ ${preset.labelBn} সেট হয়েছে',
                                ),
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? preset.primary.withValues(alpha: 0.14)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected
                                      ? preset.primary
                                      : Theme.of(context).dividerColor,
                                  width: selected ? 1.8 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [preset.deep, preset.primary],
                                      ),
                                    ),
                                    child: selected
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    preset.label(bn),
                                    style: TextStyle(
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _sectionTitle(
                context,
                lang.tr('Language Settings', 'ভাষা সেটিংস'),
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SegmentedButton<AppLang>(
                    segments: const [
                      ButtonSegment(
                        value: AppLang.en,
                        label: Text('English (Default)'),
                        icon: Icon(Icons.language_rounded),
                      ),
                      ButtonSegment(
                        value: AppLang.bn,
                        label: Text('বাংলা'),
                        icon: Icon(Icons.translate_rounded),
                      ),
                    ],
                    selected: {lang.lang},
                    onSelectionChanged: (sel) async {
                      final next = sel.first;
                      await lang.setLanguage(next);
                      if (!context.mounted) return;
                      _showToast(
                        context,
                        next == AppLang.bn
                            ? 'ভাষা বাংলায় পরিবর্তন করা হয়েছে'
                            : 'Language switched to English',
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _sectionTitle(
                context,
                lang.tr('Profile & App Updates', 'প্রোফাইল ও অ্যাপ আপডেট'),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.manage_accounts_outlined),
                      title: Text(
                        lang.tr(
                          'Edit Employee Profile & Salary',
                          'প্রোফাইল, বেতন ও অবসরের বয়স এডিট',
                        ),
                      ),
                      subtitle: Text(
                        '${employeeViewModel.profile.fullName} • ${employeeViewModel.profile.retirementAge} ${lang.tr('yrs', 'বছর')}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onOpenProfileSetup,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      onTap: hasUpdate && updateInfo != null
                          ? () => showAppUpdateDialog(
                                context,
                                info: updateInfo,
                                lang: lang,
                                isAdminPreview:
                                    employeeViewModel.profile.isAdmin,
                              )
                          : null,
                      leading: Icon(
                        hasUpdate
                            ? Icons.system_update_rounded
                            : Icons.verified_outlined,
                        color: hasUpdate
                            ? AppTheme.accentGold
                            : themeController.colorPreset.primary,
                      ),
                      title: Text(
                        hasUpdate
                            ? (updateInfo?.titleBn ??
                                lang.tr('Update Available', 'নতুন আপডেট পাওয়া গেছে'))
                            : lang.tr('App Version & Updates', 'অ্যাপ ভার্সন ও আপডেট'),
                      ),
                      subtitle: Text(
                        hasUpdate
                            ? '${lang.tr('Current', 'বর্তমান')}: v${AppUpdateInfo.currentAppVersion} → ${lang.tr('New', 'নতুন')}: v${updateInfo?.latestVersion}'
                            : '${lang.tr('Current Version', 'বর্তমান ভার্সন')}: v${AppUpdateInfo.currentAppVersion} (${AppUpdateInfo.currentAppBuild})',
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          await employeeViewModel.refreshAppUpdate();
                          if (!context.mounted) return;
                          final latest = employeeViewModel.appUpdateInfo;
                          final msg = (latest != null && latest.isUpdateAvailable)
                              ? lang.tr(
                                  'New version v${latest.latestVersion} available!',
                                  'নতুন ভার্সন v${latest.latestVersion} পাওয়া গেছে!',
                                )
                              : lang.tr(
                                  'You are using the latest version.',
                                  'আপনি সর্বশেষ ভার্সনটিই ব্যবহার করছেন।',
                                );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(msg)),
                          );
                        },
                        child: Text(lang.tr('Check', 'যাচাই')),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.dangerRed,
                  side: const BorderSide(color: AppTheme.dangerRed),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  onSignOut();
                },
                icon: const Icon(Icons.logout_rounded),
                label: Text(lang.tr('Sign Out', 'অ্যাকাউন্ট থেকে লগআউট')),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
    );
  }
}

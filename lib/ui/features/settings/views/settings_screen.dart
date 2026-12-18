import 'package:flutter/material.dart';
import 'package:employeer_app/domain/models/app_update_info.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/app_update_dialog.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';
import 'package:employeer_app/ui/features/settings/widgets/accent_color_picker.dart';
import 'package:employeer_app/ui/features/settings/widgets/app_update_tile.dart';
import 'package:employeer_app/ui/features/settings/widgets/language_selector_card.dart';
import 'package:employeer_app/ui/features/settings/widgets/settings_menu_tile.dart';
import 'package:employeer_app/ui/features/settings/widgets/settings_profile_card.dart';
import 'package:employeer_app/ui/features/settings/widgets/settings_section.dart';
import 'package:employeer_app/ui/features/settings/widgets/sign_out_confirmation_sheet.dart';
import 'package:employeer_app/ui/features/settings/widgets/theme_preview_card.dart';

class SettingsScreen extends StatefulWidget {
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

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late EmployeeProfile _profile;
  late double _effectiveBasic;
  AppUpdateInfo? _updateInfo;
  late bool _hasUpdate;
  bool _signedOut = false;

  @override
  void initState() {
    super.initState();
    _syncFromViewModel();
    widget.employeeViewModel.addListener(_onViewModelChanged);
  }

  @override
  void dispose() {
    if (!_signedOut) {
      widget.employeeViewModel.removeListener(_onViewModelChanged);
    }
    super.dispose();
  }

  void _syncFromViewModel() {
    _profile = widget.employeeViewModel.profile;
    _effectiveBasic = widget.employeeViewModel.effectiveBasicSalary;
    _updateInfo = widget.employeeViewModel.appUpdateInfo;
    _hasUpdate = widget.employeeViewModel.hasAppUpdate;
  }

  void _onViewModelChanged() {
    if (_signedOut || !mounted) return;
    setState(_syncFromViewModel);
  }

  void _showToast(BuildContext context, String message) {
    final cs = Theme.of(context).colorScheme;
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
              Icon(
                Icons.check_circle_rounded,
                color: cs.primaryContainer,
                size: 18,
              ),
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
        widget.themeController,
        widget.languageController,
      ]),
      builder: (context, _) {
        final lang = widget.languageController;
        final bn = lang.isBn;
        final cs = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final p = _profile;
        final updateInfo = _updateInfo;
        final hasUpdate = _hasUpdate;
        final primaryText = isDark ? Colors.white : AppTheme.inkDark;
        final secondaryText = isDark ? Colors.white60 : AppTheme.mutedSlate;

        return Scaffold(
          appBar: AppBar(title: Text(lang.tr('Settings', 'সেটিংস'))),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                SettingsProfileCard(
                  profile: p,
                  effectiveBasicSalary: _effectiveBasic,
                  lang: lang,
                  onEditProfile: widget.onOpenProfileSetup,
                ),
                const SizedBox(height: 20),
                SettingsSection(
                  title: lang.tr('Appearance & Theme', 'অ্যাপিয়ারেন্স ও থিম'),
                  showDividers: false,
                  contentPadding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      lang.tr('Display Mode', 'ডিসপ্লে মোড'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ThemeModeSelectorGrid(
                      selectedMode: widget.themeController.themeMode,
                      lang: lang,
                      onSelect: (mode) async {
                        await widget.themeController.setThemeMode(mode);
                        if (!context.mounted) return;
                        final label = switch (mode) {
                          ThemeMode.light => lang.tr(
                            'Light Mode enabled',
                            'লাইট মোড চালু হয়েছে',
                          ),
                          ThemeMode.dark => lang.tr(
                            'Dark Mode enabled',
                            'ডার্ক মোড চালু হয়েছে',
                          ),
                          ThemeMode.system => lang.tr(
                            'System Theme enabled',
                            'সিস্টেম থিম চালু হয়েছে',
                          ),
                        };
                        _showToast(context, label);
                      },
                    ),
                    const SizedBox(height: 18),
                    Text(
                      lang.tr('Accent Color', 'অ্যাকসেন্ট কালার'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AccentColorPicker(
                      selectedPreset: widget.themeController.colorPreset,
                      lang: lang,
                      onSelect: (preset) async {
                        await widget.themeController.setColorPreset(preset);
                        if (!context.mounted) return;
                        _showToast(
                          context,
                          lang.tr(
                            'Theme color set to ${preset.labelEn}',
                            'থিমের রঙ ${preset.labelBn} সেট হয়েছে',
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SettingsSection(
                  title: lang.tr('Language', 'ভাষা নির্বাচন'),
                  showDividers: false,
                  contentPadding: const EdgeInsets.all(14),
                  children: [
                    LanguageSelectorCard(
                      selectedLang: lang.lang,
                      onSelect: (next) async {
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
                  ],
                ),
                const SizedBox(height: 20),
                SettingsSection(
                  title: lang.tr('Preferences & App', 'প্রেফারেন্স ও অ্যাপ'),
                  children: [
                    SettingsMenuTile(
                      icon: Icons.manage_accounts_outlined,
                      title: lang.tr(
                        'Profile, Pay Scale & Retirement',
                        'প্রোফাইল, পে-স্কেল ও অবসরের বয়স',
                      ),
                      subtitle:
                          '${p.fullName} • ${BnFormatters.number(p.retirementAge, isBn: bn)} ${lang.tr('yrs policy', 'বছর নীতি')}',
                      onTap: widget.onOpenProfileSetup,
                    ),
                    SettingsMenuTile(
                      icon: Icons.receipt_long_outlined,
                      iconColor: AppTheme.infoBlue,
                      title: lang.tr(
                        'Auto Income Tax (TDS)',
                        'স্বয়ংক্রিয় আয়কর (TDS)',
                      ),
                      subtitle: lang.tr(
                        'Include monthly TDS slab calculation in payslips',
                        'মাসিক পে-স্লিপে স্বয়ংক্রিয় আয়কর হিসাব অন্তর্ভুক্ত করুন',
                      ),
                      trailing: Switch.adaptive(
                        value: p.autoIncomeTax,
                        onChanged: (val) async {
                          await widget.employeeViewModel.updateProfile(
                            p.copyWith(autoIncomeTax: val),
                          );
                          if (!context.mounted) return;
                          _showToast(
                            context,
                            val
                                ? lang.tr(
                                    'Auto Income Tax enabled',
                                    'স্বয়ংক্রিয় আয়কর চালু হয়েছে',
                                  )
                                : lang.tr(
                                    'Auto Income Tax disabled',
                                    'স্বয়ংক্রিয় আয়কর বন্ধ হয়েছে',
                                  ),
                          );
                        },
                      ),
                      onTap: () async {
                        final next = !p.autoIncomeTax;
                        await widget.employeeViewModel.updateProfile(
                          p.copyWith(autoIncomeTax: next),
                        );
                        if (!context.mounted) return;
                        _showToast(
                          context,
                          next
                              ? lang.tr(
                                  'Auto Income Tax enabled',
                                  'স্বয়ংক্রিয় আয়কর চালু হয়েছে',
                                )
                              : lang.tr(
                                  'Auto Income Tax disabled',
                                  'স্বয়ংক্রিয় আয়কর বন্ধ হয়েছে',
                                ),
                        );
                      },
                    ),
                    AppUpdateTile(
                      updateInfo: updateInfo,
                      hasUpdate: hasUpdate,
                      lang: lang,
                      onCheckUpdates: () async {
                        await widget.employeeViewModel.refreshAppUpdate();
                        return widget.employeeViewModel.appUpdateInfo;
                      },
                      onOpenUpdateDialog: hasUpdate && updateInfo != null
                          ? () => showAppUpdateDialog(
                              context,
                              info: updateInfo,
                              lang: lang,
                              isAdminPreview: p.isAdmin,
                            )
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: cs.error.withValues(alpha: 0.1),
                      foregroundColor: cs.error,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () async {
                      final confirmed = await showSignOutConfirmationSheet(
                        context,
                        lang: lang,
                      );
                      if (!confirmed || !context.mounted) return;
                      _signedOut = true;
                      widget.employeeViewModel.removeListener(
                        _onViewModelChanged,
                      );
                      Navigator.of(context).pop();
                      widget.onSignOut();
                    },
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(
                      lang.tr('Sign Out', 'অ্যাকাউন্ট থেকে লগআউট'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    '${lang.tr('Service Companion', 'চাকরিজীবী সাথী')} • v${AppUpdateInfo.currentAppVersion} (${lang.tr('Build', 'বিল্ড')} ${AppUpdateInfo.currentAppBuild})',
                    style: TextStyle(
                      fontSize: 12,
                      color: secondaryText,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

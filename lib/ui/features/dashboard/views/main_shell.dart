import 'package:flutter/material.dart';
import 'package:employeer_app/data/repositories/employee_repository.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/app_update_dialog.dart';
import 'package:employeer_app/ui/core/widgets/language_toggle_button.dart';
import 'package:employeer_app/ui/features/admin/views/admin_panel_screen.dart';
import 'package:employeer_app/ui/features/auth/view_models/auth_view_model.dart';
import 'package:employeer_app/ui/features/auth/views/profile_setup_screen.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';
import 'package:employeer_app/ui/features/dashboard/views/dashboard_screen.dart';
import 'package:employeer_app/ui/features/leaves/views/leaves_screen.dart';
import 'package:employeer_app/ui/features/payslip/views/payslip_screen.dart';
import 'package:employeer_app/ui/features/settings/views/settings_screen.dart';
import 'package:employeer_app/ui/features/tools/views/tools_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.repository,
    required this.authViewModel,
    required this.languageController,
    required this.themeController,
    required this.profile,
  });

  final EmployeeRepository repository;
  final AuthViewModel authViewModel;
  final LanguageController languageController;
  final ThemeController themeController;
  final EmployeeProfile profile;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final EmployeeViewModel _employeeVm;
  int _selectedIndex = 0;
  String? _handledUpdateKey;
  bool _suspensionHandled = false;

  @override
  void initState() {
    super.initState();
    _employeeVm = EmployeeViewModel(
      repository: widget.repository,
      profile: widget.profile,
    );
    _employeeVm.addListener(_handleAppUpdateSignal);
    _employeeVm.loadWorkspace();
  }

  void _handleAppUpdateSignal() {
    if (!_employeeVm.profile.isActive && !_suspensionHandled && mounted) {
      _suspensionHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.authViewModel.updateSessionProfile(
          _employeeVm.profile,
          persist: false,
        );
      });
      return;
    }

    final info = _employeeVm.appUpdateInfo;
    if (info == null || !info.isUpdateAvailable) return;
    final key =
        '${info.latestVersion}_${info.latestBuild}_${info.isForceUpdate}';
    if (_handledUpdateKey == key) return;
    _handledUpdateKey = key;

    // Show native Android system notification when a new update is detected.
    AppUpdateService.showSystemNotification(
      title: '${info.titleBn} (v${info.latestVersion})',
      body: info.releaseNotesBn.isNotEmpty
          ? info.releaseNotesBn
          : widget.languageController.tr(
              'Tap to download and install the latest version.',
              'নতুন ভার্সন ডাউনলোড ও ইনস্টল করতে ট্যাপ করুন।',
            ),
    );

    // Show optional updates as a dismissible dialog; mandatory updates use MandatoryUpdateScreen.
    if (!info.isForceUpdate && !_employeeVm.profile.isAdmin && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showAppUpdateDialog(
          context,
          info: info,
          lang: widget.languageController,
          isAdminPreview: false,
        );
      });
    }
  }

  @override
  void dispose() {
    _employeeVm
      ..removeListener(_handleAppUpdateSignal)
      ..dispose();
    super.dispose();
  }

  Future<void> _openProfileSetup() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ProfileSetupScreen(
          profile: _employeeVm.profile,
          languageController: widget.languageController,
          onSave: (updated) async {
            final res = await _employeeVm.updateProfile(updated);
            await widget.authViewModel
                .updateSessionProfile(updated, persist: false);
            return res;
          },
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SettingsScreen(
          themeController: widget.themeController,
          languageController: widget.languageController,
          employeeViewModel: _employeeVm,
          onOpenProfileSetup: _openProfileSetup,
          onSignOut: widget.authViewModel.signOut,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.languageController,
        _employeeVm,
      ]),
      builder: (context, _) {
        final lang = widget.languageController;
        final isAdmin = widget.profile.isAdmin;
        final updateInfo = _employeeVm.appUpdateInfo;

        if (!isAdmin &&
            updateInfo != null &&
            updateInfo.isUpdateAvailable &&
            updateInfo.isForceUpdate) {
          return MandatoryUpdateScreen(
            info: updateInfo,
            lang: lang,
            onRecheck: _employeeVm.refreshAppUpdate,
            onSignOut: widget.authViewModel.signOut,
          );
        }

        final pages = <Widget>[
          DashboardScreen(
            viewModel: _employeeVm,
            languageController: lang,
            themeController: widget.themeController,
            onOpenProfile: _openProfileSetup,
            onNavigateTab: (index) => setState(() => _selectedIndex = index),
          ),
          PayslipScreen(
            viewModel: _employeeVm,
            languageController: lang,
          ),
          LeavesScreen(
            viewModel: _employeeVm,
            languageController: lang,
          ),
          ToolsScreen(
            viewModel: _employeeVm,
            languageController: lang,
          ),
          if (isAdmin)
            AdminPanelScreen(
              viewModel: _employeeVm,
              languageController: lang,
            ),
        ];

        final destinations = <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.space_dashboard_outlined),
            selectedIcon: const Icon(Icons.space_dashboard_rounded),
            label: lang.tr('Dashboard', 'ড্যাশবোর্ড'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: lang.tr('Payslip', 'পে-স্লিপ'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_available_outlined),
            selectedIcon: const Icon(Icons.event_available_rounded),
            label: lang.tr('Leaves', 'ছুটি'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_mosaic_outlined),
            selectedIcon: const Icon(Icons.auto_awesome_mosaic_rounded),
            label: lang.tr('Tools', 'টুলস'),
          ),
          if (isAdmin)
            NavigationDestination(
              icon: const Icon(Icons.admin_panel_settings_outlined),
              selectedIcon: const Icon(Icons.admin_panel_settings_rounded),
              label: lang.tr('Admin', 'অ্যাডমিন'),
            ),
        ];

        final titles = [
          lang.tr('Employee Dashboard', 'চাকরিজীবী ড্যাশবোর্ড'),
          lang.tr('Payslip & Loans', 'মাসিক পে-স্লিপ ও লোন'),
          lang.tr('Leaves & Encashment', 'ছুটি ও নগদায়ন'),
          lang.tr('Tools & Reminders', 'টুলস ও রিমাইন্ডার'),
          if (isAdmin) lang.tr('Admin Panel', 'অ্যাডমিন প্যানেল'),
        ];

        final safeIndex = _selectedIndex.clamp(0, pages.length - 1);

        return Scaffold(
          appBar: AppBar(
            title: Text(titles[safeIndex]),
            actions: [
              LanguageToggleButton(controller: lang),
              const SizedBox(width: 4),
              Stack(
                children: [
                  IconButton(
                    tooltip: lang.tr('Settings', 'সেটিংস'),
                    onPressed: _openSettings,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                  if (_employeeVm.hasAppUpdate)
                    const Positioned(
                      right: 10,
                      top: 10,
                      child: CircleAvatar(
                        radius: 4.5,
                        backgroundColor: AppTheme.accentGold,
                      ),
                    ),
                ],
              ),
              IconButton(
                tooltip: lang.tr('Sign Out', 'লগআউট'),
                onPressed: widget.authViewModel.signOut,
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
          body: Column(
            children: [
              if (_employeeVm.profileSyncError != null)
                Material(
                  color: AppTheme.dangerRed.withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: AppTheme.dangerRed,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${lang.tr('Cloud sync failed', 'ক্লাউড সিঙ্ক হয়নি')}: ${_employeeVm.profileSyncError}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.dangerRed,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: _employeeVm.retryProfileSync,
                          child: Text(lang.tr('Retry', 'আবার চেষ্টা')),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: IndexedStack(index: safeIndex, children: pages),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Theme.of(context)
                        .colorScheme
                        .outlineVariant
                        .withValues(alpha: 0.45),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? 0.35
                            : 0.08,
                      ),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    height: 68,
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    indicatorColor: widget.themeController.colorPreset.primary
                        .withValues(alpha: 0.14),
                    indicatorShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    iconTheme: WidgetStateProperty.resolveWith((states) {
                      final selected = states.contains(WidgetState.selected);
                      return IconThemeData(
                        size: selected ? 24 : 22,
                        color: selected
                            ? widget.themeController.colorPreset.primary
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.68),
                      );
                    }),
                    labelTextStyle: WidgetStateProperty.resolveWith((states) {
                      final selected = states.contains(WidgetState.selected);
                      return TextStyle(
                        fontSize: 11.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? widget.themeController.colorPreset.primary
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.72),
                      );
                    }),
                  ),
                  child: NavigationBar(
                    selectedIndex: safeIndex,
                    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                    onDestinationSelected: (i) =>
                        setState(() => _selectedIndex = i),
                    destinations: destinations,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

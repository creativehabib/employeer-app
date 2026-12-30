import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:employeer_app/data/repositories/employee_repository.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/data/services/call_service.dart';
import 'package:employeer_app/data/services/push_notification_service.dart';
import 'package:employeer_app/data/services/ringtone_service.dart';
import 'package:employeer_app/domain/models/call_session.dart';
import 'package:employeer_app/domain/models/community_profile.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/app_update_dialog.dart';
import 'package:employeer_app/ui/core/widgets/language_toggle_button.dart';
import 'package:employeer_app/ui/features/admin/views/admin_panel_screen.dart';
import 'package:employeer_app/ui/features/auth/view_models/auth_view_model.dart';
import 'package:employeer_app/ui/features/auth/views/profile_setup_screen.dart';
import 'package:employeer_app/ui/features/auth/widgets/privacy_guarantee_dialog.dart';
import 'package:employeer_app/ui/features/community/view_models/call_controller.dart';
import 'package:employeer_app/ui/features/community/views/call_screen.dart';
import 'package:employeer_app/ui/features/community/views/chat_screen.dart';
import 'package:employeer_app/ui/features/community/widgets/incoming_call_dialog.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';
import 'package:employeer_app/ui/features/dashboard/views/dashboard_screen.dart';
import 'package:employeer_app/ui/features/dashboard/widgets/custom_bottom_navigation_bar.dart';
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

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  late final EmployeeViewModel _employeeVm;
  StreamSubscription<CallSession?>? _incomingCallSub;
  String? _activeIncomingCallId;
  bool _incomingDialogOpen = false;
  int _selectedIndex = 0;
  String? _handledUpdateKey;
  bool _suspensionHandled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _employeeVm = EmployeeViewModel(
      repository: widget.repository,
      profile: widget.profile,
    );
    _employeeVm.addListener(_handleAppUpdateSignal);
    _employeeVm.loadWorkspace();
    PushNotificationService.syncTokenForUser(widget.profile.id);
    PushNotificationService.onCallAccepted = _handleCallkitAccepted;
    PushNotificationService.onChatNotificationTapped = _handleChatNotifTap;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final pendingCall =
          await PushNotificationService.consumePendingAcceptedCall();
      if (pendingCall != null && mounted) {
        await _handleCallkitAccepted(pendingCall);
        _startIncomingCallListener();
        return;
      }
      _startIncomingCallListener();
      final pendingChat =
          await PushNotificationService.consumePendingChatOpen();
      if (pendingChat != null && mounted) {
        await _handleChatNotifTap(pendingChat);
        return;
      }
      await PrivacyGuaranteeDialog.showIfNeeded(
        context,
        languageController: widget.languageController,
      );
      if (!mounted) return;
      await PushNotificationService.requestBackgroundCallPermissionsOnce();
      await PushNotificationService.syncTokenForUser(widget.profile.id);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      PushNotificationService.consumePendingAcceptedCall().then((pending) {
        if (pending != null && mounted) {
          _handleCallkitAccepted(pending);
        }
      });
    }
  }

  void _startIncomingCallListener() {
    if (!mounted || _incomingCallSub != null) return;
    _incomingCallSub = CallService.watchIncomingCall(
      widget.profile.id,
    ).listen(_handleIncomingCall);
  }

  Future<void> _handleChatNotifTap(Map<String, dynamic> data) async {
    if (!mounted) return;
    final senderId = (data['senderId'] ?? '').toString().trim();
    if (senderId.isEmpty) return;
    final senderName = (data['senderName'] ?? 'Colleague').toString();

    CommunityProfile peer = CommunityProfile(
      uid: senderId,
      fullName: senderName,
      designation: '',
      organizationName: '',
      organizationType: _employeeVm.profile.organizationType,
    );
    try {
      final doc = await FirebaseFirestore.instance
          .collection('public_profiles')
          .doc(senderId)
          .get();
      final raw = doc.data();
      if (doc.exists && raw != null) {
        peer = CommunityProfile.fromMap(raw);
      }
    } catch (_) {}

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          myProfile: _employeeVm.profile,
          peer: peer,
          languageController: widget.languageController,
        ),
      ),
    );
  }

  Future<void> _handleCallkitAccepted(Map<String, dynamic> data) async {
    if (!mounted) return;
    final callId = (data['callId'] ?? '').toString();
    if (callId.isEmpty) return;
    _activeIncomingCallId = callId;
    try {
      final session = await CallService.getCallById(callId);
      if (!mounted || session == null || session.status != CallStatus.ringing) {
        return;
      }
      RingtoneService.stop();
      try {
        await FlutterCallkitIncoming.endCall(callId);
      } catch (_) {}
      if (!mounted) return;
      if (_incomingDialogOpen && Navigator.of(context).canPop()) {
        _incomingDialogOpen = false;
        Navigator.of(context).pop();
      }
      _activeIncomingCallId = session.callId;
      final me = _employeeVm.profile;
      final controller = CallController(
        myUid: me.id,
        myName: me.fullName,
        myPhoto: me.photoBase64,
        peerUid: session.callerId,
        peerName: session.callerName,
        peerPhoto: session.callerPhoto,
        isVideo: session.isVideo,
        incomingSession: session,
      );
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => CallScreen(
            controller: controller,
            languageController: widget.languageController,
          ),
        ),
      );
    } catch (_) {}
  }

  void _handleIncomingCall(CallSession? session) {
    if (!mounted) return;
    if (session == null) {
      RingtoneService.stop();
      if (_incomingDialogOpen && Navigator.of(context).canPop()) {
        _incomingDialogOpen = false;
        _activeIncomingCallId = null;
        Navigator.of(context).pop();
      }
      return;
    }
    if (_activeIncomingCallId == session.callId || _incomingDialogOpen) return;
    _activeIncomingCallId = session.callId;
    _incomingDialogOpen = true;
    RingtoneService.startIncomingRingtone();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => IncomingCallDialog(
        session: session,
        languageController: widget.languageController,
        onDecline: () async {
          RingtoneService.stop();
          _incomingDialogOpen = false;
          if (Navigator.of(ctx).canPop()) {
            Navigator.of(ctx).pop();
          }
          await CallService.updateStatus(session.callId, CallStatus.rejected);
        },
        onAccept: () {
          RingtoneService.stop();
          _incomingDialogOpen = false;
          if (Navigator.of(ctx).canPop()) {
            Navigator.of(ctx).pop();
          }
          final me = _employeeVm.profile;
          final controller = CallController(
            myUid: me.id,
            myName: me.fullName,
            myPhoto: me.photoBase64,
            peerUid: session.callerId,
            peerName: session.callerName,
            peerPhoto: session.callerPhoto,
            isVideo: session.isVideo,
            incomingSession: session,
          );
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => CallScreen(
                controller: controller,
                languageController: widget.languageController,
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      RingtoneService.stop();
      _incomingDialogOpen = false;
    });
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
    WidgetsBinding.instance.removeObserver(this);
    PushNotificationService.onCallAccepted = null;
    PushNotificationService.onChatNotificationTapped = null;
    _incomingCallSub?.cancel();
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
            await widget.authViewModel.updateSessionProfile(
              updated,
              persist: false,
            );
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
      listenable: Listenable.merge([widget.languageController, _employeeVm]),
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
            onOpenSettings: _openSettings,
            onSignOut: widget.authViewModel.signOut,
            onNavigateTab: (index) => setState(() => _selectedIndex = index),
          ),
          PayslipScreen(viewModel: _employeeVm, languageController: lang),
          LeavesScreen(viewModel: _employeeVm, languageController: lang),
          ToolsScreen(viewModel: _employeeVm, languageController: lang),
          if (isAdmin)
            AdminPanelScreen(viewModel: _employeeVm, languageController: lang),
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
          appBar: safeIndex == 0
              ? null
              : AppBar(
                  title: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(titles[safeIndex]),
                  ),
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(1),
                    child: Divider(height: 1, color: context.tokens.border),
                  ),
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
                          Positioned(
                            right: 10,
                            top: 10,
                            child: CircleAvatar(
                              radius: 4.5,
                              backgroundColor: context.tokens.warning,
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
          bottomNavigationBar: CustomBottomNavigationBar(
            selectedIndex: safeIndex,
            isAdmin: isAdmin,
            lang: lang,
            preset: widget.themeController.colorPreset,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          ),
        );
      },
    );
  }
}

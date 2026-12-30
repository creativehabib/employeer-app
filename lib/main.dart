import 'package:flutter/material.dart';
import 'package:employeer_app/data/repositories/employee_repository.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/data/services/local_storage_service.dart';
import 'package:employeer_app/data/services/push_notification_service.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/features/auth/view_models/auth_view_model.dart';
import 'package:employeer_app/ui/features/auth/views/account_suspended_screen.dart';
import 'package:employeer_app/ui/features/auth/views/email_verification_screen.dart';
import 'package:employeer_app/ui/features/auth/views/login_screen.dart';
import 'package:employeer_app/ui/features/auth/views/welcome_splash_screen.dart';
import 'package:employeer_app/ui/features/dashboard/views/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppUpdateService.initInstalledVersion();
  final localStorage = await LocalStorageService.create();
  final firebaseReady = await EmployeeRepository.tryInitFirebase();
  var skipSplash = false;
  if (firebaseReady) {
    await PushNotificationService.initialize();
    skipSplash = await PushNotificationService.hasPendingLaunchIntent();
  }
  final repository = EmployeeRepository(
    localStorage: localStorage,
    firebaseReady: firebaseReady,
  );
  final languageController = LanguageController(storage: localStorage);
  final themeController = ThemeController(storage: localStorage);

  runApp(
    EmployeerApp(
      repository: repository,
      languageController: languageController,
      themeController: themeController,
      skipSplash: skipSplash,
    ),
  );
}

class EmployeerApp extends StatefulWidget {
  const EmployeerApp({
    super.key,
    required this.repository,
    this.languageController,
    this.themeController,
    this.skipSplash = false,
  });

  final EmployeeRepository repository;
  final LanguageController? languageController;
  final ThemeController? themeController;
  final bool skipSplash;

  @override
  State<EmployeerApp> createState() => _EmployeerAppState();
}

class _EmployeerAppState extends State<EmployeerApp> {
  late final AuthViewModel _authViewModel;
  late final LanguageController _languageController;
  late final ThemeController _themeController;
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    _splashDone = widget.skipSplash;
    _authViewModel = AuthViewModel(repository: widget.repository)
      ..restoreSession();
    _languageController = widget.languageController ?? LanguageController();
    _themeController = widget.themeController ?? ThemeController();
  }

  @override
  void dispose() {
    _authViewModel.dispose();
    if (widget.languageController == null) {
      _languageController.dispose();
    }
    if (widget.themeController == null) {
      _themeController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _authViewModel,
        _languageController,
        _themeController,
      ]),
      builder: (context, _) {
        final preset = _themeController.colorPreset;
        return MaterialApp(
          title: 'Service Companion',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(preset),
          darkTheme: AppTheme.dark(preset),
          themeMode: _themeController.themeMode,
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    if (!_splashDone) {
      return WelcomeSplashScreen(
        key: const ValueKey('welcome_splash'),
        onFinished: () {
          if (mounted) {
            setState(() => _splashDone = true);
          }
        },
      );
    }

    if (_authViewModel.isLoading && !_authViewModel.isAuthenticated) {
      return const Scaffold(
        backgroundColor: Color(0xFF0B141A),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF00A884)),
        ),
      );
    }

    final user = _authViewModel.currentUser;
    if (user == null) {
      return LoginScreen(
        authViewModel: _authViewModel,
        languageController: _languageController,
      );
    }

    if (!user.isEmailVerified) {
      return EmailVerificationScreen(
        authViewModel: _authViewModel,
        languageController: _languageController,
      );
    }

    if (!user.isActive) {
      return AccountSuspendedScreen(
        authViewModel: _authViewModel,
        languageController: _languageController,
      );
    }

    return MainShell(
      key: ValueKey(user.id),
      repository: widget.repository,
      authViewModel: _authViewModel,
      languageController: _languageController,
      themeController: _themeController,
      profile: user,
    );
  }
}

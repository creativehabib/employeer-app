import 'package:flutter/material.dart';
import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/language_toggle_button.dart';
import 'package:employeer_app/ui/core/widgets/pay_scale_allowances_field.dart';
import 'package:employeer_app/ui/core/widgets/retirement_age_field.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';
import 'package:employeer_app/ui/features/auth/view_models/auth_view_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authViewModel,
    required this.languageController,
  });

  final AuthViewModel authViewModel;
  final LanguageController languageController;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _designationCtrl = TextEditingController();
  final _orgNameCtrl = TextEditingController();
  final _basicCtrl = TextEditingController(text: '22000');
  final _pre2026BasicCtrl = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  OrganizationType _orgType = OrganizationType.government;
  int _payGrade = 9;
  int _retirementAge = 59;
  PostingArea _postingArea = PostingArea.dhakaCity;
  int _childrenCount = 0;
  bool _isPre2026Base = false;
  DateTime _dob = DateTime(1994, 1, 15);
  DateTime _joiningDate = DateTime(2021, 1, 10);

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _designationCtrl.dispose();
    _orgNameCtrl.dispose();
    _basicCtrl.dispose();
    _pre2026BasicCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime initial,
    required DateTime first,
    required DateTime last,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) {
      setState(() => onPicked(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isRegisterMode) {
      await widget.authViewModel.signIn(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      return;
    }

    final basic = double.tryParse(_basicCtrl.text.trim()) ?? 22000.0;
    final preBasic = double.tryParse(_pre2026BasicCtrl.text.trim());
    final hra = BdPayScaleData.calculateHouseRent(
      basicSalary: (preBasic != null && preBasic > 0) ? preBasic : basic,
      area: _postingArea,
      customPercent: _orgType == OrganizationType.private ? 40 : 45,
    );
    final draft = EmployeeProfile(
      id: 'pending',
      fullName: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      designation: _designationCtrl.text.trim(),
      organizationName: _orgNameCtrl.text.trim(),
      organizationType: _orgType,
      dateOfBirth: _dob,
      joiningDate: _joiningDate,
      retirementAge: _retirementAge,
      payGrade: _payGrade,
      basicSalary: basic,
      pre2026Basic: (preBasic != null && preBasic > 0) ? preBasic : null,
      postingArea: _postingArea,
      childrenCount: _childrenCount,
      houseRentPercent: hra.percent,
      createdAt: _isPre2026Base ? DateTime(2025, 6, 30) : DateTime.now(),
    );

    await widget.authViewModel.register(
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
      draftProfile: draft,
    );
  }

  Future<void> _demoLogin(String email, String password) async {
    _emailCtrl.text = email;
    _passwordCtrl.text = password;
    await widget.authViewModel.signIn(email: email, password: password);
  }

  Future<void> _showForgotPasswordDialog() async {
    final lang = widget.languageController;
    final emailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    var sending = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(lang.tr('Reset Password', 'পাসওয়ার্ড রিসেট')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                lang.tr(
                  'Enter your registered email address to receive a password reset link.',
                  'পাসওয়ার্ড রিসেট লিংক পেতে আপনার নিবন্ধিত ইমেইল ঠিকানা লিখুন।',
                ),
                style: TextStyle(
                  fontSize: 13,
                  color: context.tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: lang.tr('Email Address', 'ইমেইল ঠিকানা'),
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogError!,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.tokens.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.of(dialogCtx).pop(),
              child: Text(lang.tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: sending
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      if (!email.contains('@')) {
                        setModalState(() {
                          dialogError = lang.tr(
                            'Enter a valid email address',
                            'সঠিক ইমেইল দিন',
                          );
                        });
                        return;
                      }
                      setModalState(() {
                        sending = true;
                        dialogError = null;
                      });
                      final ok = await widget.authViewModel
                          .sendPasswordResetEmail(email);
                      if (!dialogCtx.mounted) return;
                      if (ok) {
                        Navigator.of(dialogCtx).pop();
                        if (mounted) {
                          ScaffoldMessenger.of(this.context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(
                                  lang.tr(
                                    'Password reset email sent to $email',
                                    '$email ঠিকানায় পাসওয়ার্ড রিসেট ইমেইল পাঠানো হয়েছে',
                                  ),
                                ),
                              ),
                            );
                        }
                      } else {
                        setModalState(() {
                          sending = false;
                          dialogError = widget.authViewModel.errorMessage;
                        });
                      }
                    },
              child: sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(lang.tr('Send Link', 'লিংক পাঠান')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.authViewModel,
        widget.languageController,
      ]),
      builder: (context, _) {
        final vm = widget.authViewModel;
        final lang = widget.languageController;
        final bn = lang.isBn;

        final cs = Theme.of(context).colorScheme;
        final isLight = Theme.of(context).brightness == Brightness.light;

        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.workspace_premium_rounded,
                              color: cs.primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.tr(
                                    'Service Companion',
                                    'চাকরিজীবী সাথী',
                                  ),
                                  style: TextStyle(
                                    color: cs.onSurface,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  lang.tr(
                                    'Payroll, Leaves, Recreation & Retirement Suite',
                                    'বেতন, ছুটি, শ্রান্তি বিনোদন ও অবসর সহকারী',
                                  ),
                                  style: TextStyle(
                                    color: cs.onSurface.withValues(alpha: 0.65),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          LanguageToggleButton(
                            controller: lang,
                            onLightBackground: isLight,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                vm.isFirebaseReady
                                    ? Icons.cloud_done_rounded
                                    : Icons.offline_bolt_rounded,
                                size: 15,
                                color: cs.primary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  vm.isFirebaseReady
                                      ? lang.tr(
                                          'Firebase Cloud Connected',
                                          'Firebase ক্লাউড সংযুক্ত',
                                        )
                                      : lang.tr(
                                          'Local Preview Mode',
                                          'লোকাল প্রিভিউ মোড',
                                        ),
                                  style: TextStyle(
                                    color: cs.primary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      AppSurfaceCard(
                        radius: 24,
                        padding: const EdgeInsets.all(22),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SegmentedButton<bool>(
                                segments: [
                                  ButtonSegment(
                                    value: false,
                                    label: Text(lang.tr('Sign In', 'লগইন')),
                                    icon: const Icon(Icons.login_rounded),
                                  ),
                                  ButtonSegment(
                                    value: true,
                                    label: Text(
                                      lang.tr('Register', 'রেজিস্ট্রেশন'),
                                    ),
                                    icon: const Icon(Icons.person_add_rounded),
                                  ),
                                ],
                                selected: {_isRegisterMode},
                                onSelectionChanged: (sel) {
                                  vm.clearError();
                                  setState(() => _isRegisterMode = sel.first);
                                },
                              ),
                              const SizedBox(height: 20),
                              if (vm.errorMessage != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: context.tokens.errorSoft,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: context.tokens.error.withValues(
                                        alpha: 0.32,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    vm.errorMessage!,
                                    style: TextStyle(
                                      color: context.tokens.error,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText: lang.tr(
                                    'Email Address',
                                    'ইমেইল ঠিকানা',
                                  ),
                                  prefixIcon: const Icon(Icons.email_outlined),
                                ),
                                validator: (v) {
                                  if (v == null || !v.contains('@')) {
                                    return lang.tr(
                                      'Enter a valid email address',
                                      'সঠিক ইমেইল দিন',
                                    );
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _passwordCtrl,
                                obscureText: _obscurePassword,
                                decoration: InputDecoration(
                                  labelText: lang.tr('Password', 'পাসওয়ার্ড'),
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.length < 6) {
                                    return lang.tr(
                                      'Password must be at least 6 characters',
                                      'কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দিন',
                                    );
                                  }
                                  return null;
                                },
                              ),
                              if (!_isRegisterMode && vm.isFirebaseReady)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _showForgotPasswordDialog,
                                    child: Text(
                                      lang.tr(
                                        'Forgot Password?',
                                        'পাসওয়ার্ড ভুলে গেছেন?',
                                      ),
                                    ),
                                  ),
                                ),
                              if (_isRegisterMode) ...[
                                const SizedBox(height: 18),
                                const Divider(),
                                const SizedBox(height: 10),
                                Text(
                                  lang.tr(
                                    'Employment & Service Details',
                                    'চাকরির প্রাথমিক তথ্য',
                                  ),
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: context.tokens.primary,
                                      ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _nameCtrl,
                                  decoration: InputDecoration(
                                    labelText: lang.tr(
                                      'Full Name',
                                      'পূর্ণ নাম',
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.person_outline,
                                    ),
                                  ),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                      ? lang.tr(
                                          'Enter your full name',
                                          'আপনার নাম লিখুন',
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _designationCtrl,
                                  decoration: InputDecoration(
                                    labelText: lang.tr('Designation', 'পদবি'),
                                    prefixIcon: const Icon(Icons.work_outline),
                                  ),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                      ? lang.tr(
                                          'Enter your designation',
                                          'পদবি লিখুন',
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _orgNameCtrl,
                                  decoration: InputDecoration(
                                    labelText: lang.tr(
                                      'Organization Name',
                                      'প্রতিষ্ঠানের নাম',
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.apartment_outlined,
                                    ),
                                  ),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                      ? lang.tr(
                                          'Enter organization name',
                                          'প্রতিষ্ঠানের নাম লিখুন',
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<OrganizationType>(
                                  initialValue: _orgType,
                                  decoration: InputDecoration(
                                    labelText: lang.tr(
                                      'Organization Type',
                                      'প্রতিষ্ঠানের ধরন',
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.category_outlined,
                                    ),
                                  ),
                                  items: OrganizationType.values
                                      .map(
                                        (t) => DropdownMenuItem(
                                          value: t,
                                          child: Text(t.label(bn)),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _orgType = v);
                                    }
                                  },
                                ),
                                const SizedBox(height: 12),
                                RetirementAgeField(
                                  initialAge: _retirementAge,
                                  isBn: bn,
                                  onChanged: (age) =>
                                      setState(() => _retirementAge = age),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => _pickDate(
                                          initial: _dob,
                                          first: DateTime(1955),
                                          last: DateTime.now(),
                                          onPicked: (d) => _dob = d,
                                        ),
                                        icon: const Icon(
                                          Icons.cake_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          '${lang.tr('DOB', 'জন্ম')}: ${BnFormatters.date(_dob, isBn: bn)}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => _pickDate(
                                          initial: _joiningDate,
                                          first: DateTime(1975),
                                          last: DateTime.now(),
                                          onPicked: (d) => _joiningDate = d,
                                        ),
                                        icon: const Icon(
                                          Icons.event_available_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          '${lang.tr('Joined', 'যোগদান')}: ${BnFormatters.date(_joiningDate, isBn: bn)}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<int>(
                                        initialValue: _payGrade,
                                        isExpanded: true,
                                        decoration: InputDecoration(
                                          labelText: lang.tr(
                                            'Pay Grade',
                                            'পে-গ্রেড',
                                          ),
                                        ),
                                        items: [
                                          ...BdPayScaleData.grades.map(
                                            (g) => DropdownMenuItem(
                                              value: g.grade,
                                              child: Text(g.title(bn)),
                                            ),
                                          ),
                                          DropdownMenuItem(
                                            value: 0,
                                            child: Text(
                                              lang.tr(
                                                'Custom Scale',
                                                'কাস্টম স্কেল',
                                              ),
                                            ),
                                          ),
                                        ],
                                        onChanged: (g) {
                                          if (g == null) return;
                                          setState(() {
                                            _payGrade = g;
                                            if (g > 0) {
                                              final gradeObj =
                                                  BdPayScaleData.gradeByNumber(
                                                    g,
                                                  );
                                              _basicCtrl.text = gradeObj
                                                  .startBasic
                                                  .toStringAsFixed(0);
                                            }
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _basicCtrl,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setState(() {}),
                                        decoration: InputDecoration(
                                          labelText: _isPre2026Base
                                              ? lang.tr(
                                                  'June 2025 Basic (৳)',
                                                  'জুন ২০২৫ বেসিক (৳)',
                                                )
                                              : lang.tr(
                                                  'Current Basic (৳)',
                                                  'বর্তমান বেসিক (৳)',
                                                ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  value: _isPre2026Base,
                                  title: Text(
                                    lang.tr(
                                      'Entering June 2025 (2015 Scale) Basic?',
                                      '২০২৫ সালের জুনের (২০১৫ স্কেল) বেসিক দিচ্ছেন?',
                                    ),
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                  onChanged: (v) =>
                                      setState(() => _isPre2026Base = v),
                                ),
                                if (!_isPre2026Base &&
                                    _orgType != OrganizationType.private &&
                                    _payGrade > 0) ...[
                                  TextFormField(
                                    controller: _pre2026BasicCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      labelText: lang.tr(
                                        'Previous 2015 Basic for HRA until 2027 (Optional)',
                                        '২০২৭ পর্যন্ত বাড়িভাড়ার ভিত্তি (২০১৫ স্কেল বেসিক, ঐচ্ছিক)',
                                      ),
                                      hintText: '19460',
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                const SizedBox(height: 8),
                                PayScaleAllowancesField(
                                  postingArea: _postingArea,
                                  childrenCount: _childrenCount,
                                  payGrade: _payGrade,
                                  basicSalary:
                                      double.tryParse(_basicCtrl.text.trim()) ??
                                      22000.0,
                                  pre2026Basic: double.tryParse(
                                    _pre2026BasicCtrl.text.trim(),
                                  ),
                                  organizationType: _orgType,
                                  medicalAllowance: 1500.0,
                                  customHouseRentPercent:
                                      _orgType == OrganizationType.private
                                      ? 40.0
                                      : 45.0,
                                  isPre2026Base: _isPre2026Base,
                                  isBn: bn,
                                  onPostingAreaChanged: (area) =>
                                      setState(() => _postingArea = area),
                                  onChildrenCountChanged: (count) =>
                                      setState(() => _childrenCount = count),
                                ),
                              ],
                              const SizedBox(height: 20),
                              FilledButton(
                                onPressed: vm.isLoading ? null : _submit,
                                child: vm.isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _isRegisterMode
                                            ? lang.tr(
                                                'Register & Verify Email',
                                                'রেজিস্টার ও ইমেইল ভেরিফাই করুন',
                                              )
                                            : lang.tr('Sign In', 'লগইন করুন'),
                                      ),
                              ),
                              if (!vm.isFirebaseReady) ...[
                                const SizedBox(height: 18),
                                const Divider(),
                                const SizedBox(height: 8),
                                Text(
                                  lang.tr(
                                    'Quick Demo Accounts:',
                                    'দ্রুত ডেমো পরীক্ষা করুন:',
                                  ),
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: context.tokens.textSecondary,
                                      ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 8,
                                  children: [
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.person_outline,
                                        size: 18,
                                      ),
                                      label: Text(
                                        lang.tr(
                                          'Demo Employee',
                                          'ডেমো চাকরিজীবী',
                                        ),
                                      ),
                                      onPressed: () => _demoLogin(
                                        'employee@demo.com',
                                        'password123',
                                      ),
                                    ),
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.admin_panel_settings_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        lang.tr('Demo Admin', 'ডেমো অ্যাডমিন'),
                                      ),
                                      onPressed: () => _demoLogin(
                                        'admin@demo.com',
                                        'admin123',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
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

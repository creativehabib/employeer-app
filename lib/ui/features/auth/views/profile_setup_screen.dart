import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/data/services/community_service.dart';
import 'package:employeer_app/data/services/prayer_times_service.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/pay_scale_allowances_field.dart';
import 'package:employeer_app/ui/core/widgets/retirement_age_field.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';
import 'package:employeer_app/ui/features/auth/widgets/department_selector_field.dart';
import 'package:employeer_app/ui/features/auth/widgets/expandable_form_section.dart';
import 'package:employeer_app/ui/features/auth/widgets/live_salary_preview_card.dart';
import 'package:employeer_app/ui/features/auth/widgets/location_selector_field.dart';
import 'package:employeer_app/ui/features/auth/widgets/profile_photo_editor.dart';
import 'package:employeer_app/ui/features/auth/widgets/salary_step_selector.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({
    super.key,
    required this.profile,
    required this.languageController,
    required this.onSave,
  });

  final EmployeeProfile profile;
  final LanguageController languageController;
  final Future<dynamic> Function(EmployeeProfile updated) onSave;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _personalSectionKey = GlobalKey();
  final _datesSectionKey = GlobalKey();
  final _salarySectionKey = GlobalKey();
  final _allowancesSectionKey = GlobalKey();
  final _leaveSectionKey = GlobalKey();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _designationCtrl;
  late final TextEditingController _orgNameCtrl;
  late final TextEditingController _basicCtrl;
  late final TextEditingController _pre2026BasicCtrl;
  late final TextEditingController _houseRentCtrl;
  late final TextEditingController _medicalCtrl;
  late final TextEditingController _otherAllowanceCtrl;
  late final TextEditingController _salaryDayCtrl;
  late final TextEditingController _clLimitCtrl;
  late final TextEditingController _elBalanceCtrl;
  late final TextEditingController _customIncRateCtrl;

  late OrganizationType _orgType;
  late int _payGrade;
  late int _retirementAge;
  late PostingArea _postingArea;
  late String _division;
  late String _district;
  late String _upazila;
  late String _department;
  late int _childrenCount;
  late DateTime _dob;
  late DateTime _joiningDate;
  DateTime? _lastRecreationDate;
  late bool _autoIncomeTax;
  String? _photoBase64;
  bool _saving = false;
  bool _isDirty = false;
  bool _allowNextPop = false;

  bool _personalExpanded = true;
  bool _datesExpanded = false;
  bool _salaryExpanded = true;
  bool _allowancesExpanded = false;
  bool _leaveExpanded = false;

  bool _personalError = false;
  bool _salaryError = false;
  bool _leaveError = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p.fullName);
    _phoneCtrl = TextEditingController(text: p.phone);
    _designationCtrl = TextEditingController(text: p.designation);
    _orgNameCtrl = TextEditingController(text: p.organizationName);
    _basicCtrl = TextEditingController(text: p.basicSalary.toStringAsFixed(0));
    _pre2026BasicCtrl = TextEditingController(
      text: p.pre2026Basic != null ? p.pre2026Basic!.toStringAsFixed(0) : '',
    );
    _houseRentCtrl = TextEditingController(
      text: p.houseRentPercent.toStringAsFixed(1),
    );
    _medicalCtrl = TextEditingController(
      text: p.medicalAllowance.toStringAsFixed(0),
    );
    _otherAllowanceCtrl = TextEditingController(
      text: p.otherAllowance.toStringAsFixed(0),
    );
    _salaryDayCtrl = TextEditingController(text: '${p.salaryDayOfMonth}');
    _clLimitCtrl = TextEditingController(text: '${p.casualLeaveLimit}');
    _elBalanceCtrl = TextEditingController(text: '${p.earnedLeaveBalanceDays}');
    _customIncRateCtrl = TextEditingController(
      text: p.customIncrementRate.toStringAsFixed(1),
    );

    _orgType = p.organizationType;
    _payGrade = p.payGrade;
    _retirementAge = p.retirementAge;
    _postingArea = p.postingArea;
    _division = p.division;
    _district = p.district;
    _upazila = p.upazila;
    _department = p.department;
    _childrenCount = p.childrenCount;
    _dob = p.dateOfBirth;
    _joiningDate = p.joiningDate;
    _lastRecreationDate = p.lastRecreationLeaveDate;
    _autoIncomeTax = p.autoIncomeTax;
    _photoBase64 = p.photoBase64;

    for (final ctrl in [
      _nameCtrl,
      _phoneCtrl,
      _designationCtrl,
      _orgNameCtrl,
      _basicCtrl,
      _pre2026BasicCtrl,
      _houseRentCtrl,
      _medicalCtrl,
      _otherAllowanceCtrl,
      _salaryDayCtrl,
      _clLimitCtrl,
      _elBalanceCtrl,
      _customIncRateCtrl,
    ]) {
      ctrl.addListener(_markDirty);
    }
  }

  void _markDirty() {
    if (!_isDirty && mounted) {
      setState(() => _isDirty = true);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _designationCtrl.dispose();
    _orgNameCtrl.dispose();
    _basicCtrl.dispose();
    _pre2026BasicCtrl.dispose();
    _houseRentCtrl.dispose();
    _medicalCtrl.dispose();
    _otherAllowanceCtrl.dispose();
    _salaryDayCtrl.dispose();
    _clLimitCtrl.dispose();
    _elBalanceCtrl.dispose();
    _customIncRateCtrl.dispose();
    super.dispose();
  }

  EmployeeProfile _buildUpdatedProfile() {
    final preBasic = double.tryParse(_pre2026BasicCtrl.text.trim());
    final currentBasic = double.tryParse(_basicCtrl.text.trim()) ?? 22000;
    return widget.profile.copyWith(
      fullName: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      designation: _designationCtrl.text.trim(),
      organizationName: _orgNameCtrl.text.trim(),
      organizationType: _orgType,
      dateOfBirth: _dob,
      joiningDate: _joiningDate,
      lastRecreationLeaveDate: _lastRecreationDate,
      clearLastRecreationLeaveDate: _lastRecreationDate == null,
      retirementAge: _retirementAge,
      payGrade: _payGrade,
      basicSalary: currentBasic,
      pre2026Basic: (preBasic != null && preBasic > 0) ? preBasic : null,
      clearPre2026Basic: preBasic == null || preBasic <= 0,
      postingArea: _postingArea,
      division: _division,
      district: _district,
      upazila: _upazila,
      department: _department,
      childrenCount: _childrenCount,
      createdAt: widget.profile.createdAt ?? DateTime.now(),
      houseRentPercent: BdPayScaleData.calculateHouseRent(
        basicSalary: (preBasic != null && preBasic > 0)
            ? preBasic
            : currentBasic,
        area: _postingArea,
        payGrade: _payGrade,
        asOf: DateTime.now(),
        customPercent: double.tryParse(_houseRentCtrl.text.trim()) ?? 45,
      ).percent,
      medicalAllowance: double.tryParse(_medicalCtrl.text.trim()) ?? 1500,
      otherAllowance: double.tryParse(_otherAllowanceCtrl.text.trim()) ?? 0,
      customIncrementRate: double.tryParse(_customIncRateCtrl.text.trim()) ?? 5,
      salaryDayOfMonth: (int.tryParse(_salaryDayCtrl.text.trim()) ?? 1).clamp(
        1,
        31,
      ),
      casualLeaveLimit: int.tryParse(_clLimitCtrl.text.trim()) ?? 20,
      earnedLeaveBalanceDays: int.tryParse(_elBalanceCtrl.text.trim()) ?? 0,
      autoIncomeTax: _autoIncomeTax,
      photoBase64: _photoBase64,
      clearPhotoBase64: _photoBase64 == null || _photoBase64!.isEmpty,
    );
  }

  Future<void> _pickDate(
    DateTime initial,
    ValueChanged<DateTime> onSelected,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1955),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() {
        onSelected(picked);
        _isDirty = true;
      });
    }
  }

  Future<void> _pickPayGrade(bool bn) async {
    final options = [
      ...BdPayScaleData.grades.map(
        (g) => SearchableSheetOption<int>(
          value: g.grade,
          title: g.title(bn),
          subtitle:
              '${BnFormatters.taka(g.startBasic, isBn: bn)} – ${BnFormatters.taka(g.maxBasic, isBn: bn)}',
          trailingTag: bn
              ? 'গ্রেড ${BnFormatters.number(g.grade)}'
              : 'G-${g.grade}',
          searchTerms: '${g.grade} ${g.title(false)} ${g.title(true)}',
        ),
      ),
      SearchableSheetOption<int>(
        value: 0,
        title: bn ? 'কাস্টম / বেসরকারি স্কেল' : 'Custom / Private Scale',
        subtitle: bn
            ? 'নিজের মূল বেতন ও বাৎসরিক ইনক্রিমেন্ট হার নির্ধারণ করুন'
            : 'Configure custom basic salary and increment rate',
        trailingTag: bn ? 'কাস্টম' : 'Custom',
        searchTerms: 'custom private কাস্টম বেসরকারি',
      ),
    ];

    final chosen = await SearchableSelectionSheet.show<int>(
      context: context,
      title: bn
          ? 'বাংলাদেশ পে-স্কেল গ্রেড নির্বাচন'
          : 'Select Bangladesh Pay Scale Grade',
      options: options,
      selectedValue: _payGrade,
      searchHint: bn
          ? 'গ্রেড নম্বর বা স্যালারি দিয়ে খুঁজুন...'
          : 'Search grade number or salary...',
      emptyMessage: bn ? 'কোনো গ্রেড পাওয়া যায়নি' : 'No matching grades found',
    );

    if (chosen != null && mounted) {
      setState(() {
        _payGrade = chosen;
        _isDirty = true;
        if (chosen > 0) {
          _basicCtrl.text = BdPayScaleData.gradeByNumber(
            chosen,
          ).startBasic.toStringAsFixed(0);
        }
      });
    }
  }

  Future<bool> _save() async {
    final isNameInvalid = _nameCtrl.text.trim().isEmpty;
    final basicVal = double.tryParse(_basicCtrl.text.trim());
    final isBasicInvalid = basicVal == null || basicVal <= 0;
    final salaryDayVal = int.tryParse(_salaryDayCtrl.text.trim());
    final isSalaryDayInvalid =
        salaryDayVal == null || salaryDayVal < 1 || salaryDayVal > 31;

    setState(() {
      _personalError =
          isNameInvalid || _retirementAge < 40 || _retirementAge > 75;
      _salaryError = isBasicInvalid;
      _leaveError = isSalaryDayInvalid;
      if (_personalError) _personalExpanded = true;
      if (_salaryError) _salaryExpanded = true;
      if (_leaveError) _leaveExpanded = true;
    });

    // Wait for AnimatedSize visibility if a collapsed section had to open
    if (!(_formKey.currentState?.validate() ?? false)) {
      GlobalKey? targetKey;
      if (_personalError) {
        targetKey = _personalSectionKey;
      } else if (_salaryError) {
        targetKey = _salarySectionKey;
      } else if (_leaveError) {
        targetKey = _leaveSectionKey;
      }
      if (targetKey != null && targetKey.currentContext != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = targetKey?.currentContext;
          if (ctx != null) {
            Scrollable.ensureVisible(
              ctx,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOut,
            );
          }
        });
      }
      return false;
    }

    setState(() => _saving = true);
    try {
      final updated = _buildUpdatedProfile();
      if (_district.isNotEmpty) {
        await PrayerTimesService.savePreferredCityId(_district);
      }
      final saveRes = await widget.onSave(updated);
      // Sync safe public copy to Community directory (non-blocking)
      final showPhone = await CommunityService.loadShowPhonePreference(
        updated.id,
      );
      CommunityService.syncMyPublicProfile(updated, showPhone: showPhone);
      String? cloudErr;
      if (saveRes is ({bool syncedToCloud, String? cloudError})) {
        cloudErr = saveRes.cloudError;
      }
      if (mounted) {
        _isDirty = false;
        _allowNextPop = true;
        final messenger = ScaffoldMessenger.of(context);
        final lang = widget.languageController;
        Navigator.of(context).pop();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: cloudErr != null ? 5 : 2),
              content: Text(
                cloudErr != null
                    ? lang.tr(
                        'Saved locally only — Cloud sync failed: $cloudErr',
                        'ফোনে সেভ হয়েছে, কিন্তু সার্ভারে সিঙ্ক হয়নি: $cloudErr',
                      )
                    : lang.tr(
                        'Profile & salary settings saved',
                        'প্রোফাইল ও বেতন সেটিংস সংরক্ষিত হয়েছে',
                      ),
              ),
            ),
          );
      }
      return true;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _handleUnsavedExit() async {
    final lang = widget.languageController;
    final tokens = context.tokens;
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tokens.warningSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.save_as_rounded,
                  color: tokens.warning,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              lang.tr('Unsaved Changes', 'অসংরক্ষিত পরিবর্তন'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              lang.tr(
                'You have unsaved edits to your profile or salary details. Would you like to save before leaving?',
                'আপনার প্রোফাইল বা বেতন তথ্যে অসংরক্ষিত পরিবর্তন রয়েছে। বের হওয়ার আগে সংরক্ষণ করতে চান?',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop('save'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              child: Text(lang.tr('Save Changes', 'সংরক্ষণ করুন')),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop('discard'),
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.error,
                side: BorderSide(color: tokens.error.withValues(alpha: 0.45)),
                minimumSize: const Size(double.infinity, 46),
              ),
              child: Text(lang.tr('Discard Changes', 'বাতিল করে বের হন')),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('stay'),
              child: Text(lang.tr('Continue Editing', 'সম্পাদনা চালিয়ে যান')),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (action == 'save') {
      await _save();
    } else if (action == 'discard') {
      setState(() {
        _isDirty = false;
        _allowNextPop = true;
      });
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final gradeObj = BdPayScaleData.gradeByNumber(_payGrade);
    final draft = _buildUpdatedProfile();
    final draftPayslip = ServiceCalculator.buildPayslip(
      profile: draft,
      deductions: const [],
      loans: const [],
      isBn: bn,
    );

    final personalSummary = [
      if (_nameCtrl.text.trim().isNotEmpty) _nameCtrl.text.trim(),
      if (_designationCtrl.text.trim().isNotEmpty) _designationCtrl.text.trim(),
      '${_orgType.label(bn)} (${BnFormatters.number(_retirementAge, isBn: bn)} ${lang.tr('yrs', 'বছর')})',
    ].join(' • ');

    final datesSummary =
        '${lang.tr('DOB', 'জন্ম')}: ${BnFormatters.date(_dob, isBn: bn)} • ${lang.tr('Joined', 'যোগদান')}: ${BnFormatters.date(_joiningDate, isBn: bn)}';

    final salarySummary = _payGrade > 0
        ? '${gradeObj.title(bn)} • ${lang.tr('Basic', 'বেসিক')} ${BnFormatters.taka(double.tryParse(_basicCtrl.text) ?? 0, isBn: bn)}'
        : '${lang.tr('Custom Scale', 'কাস্টম স্কেল')} • ${BnFormatters.taka(double.tryParse(_basicCtrl.text) ?? 0, isBn: bn)}';

    final allowancesSummary =
        '${_postingArea.label(bn)} • ${lang.tr('Children', 'সন্তান')}: ${BnFormatters.number(_childrenCount, isBn: bn)}';

    final leaveSummary =
        '${_autoIncomeTax ? lang.tr('Auto TDS On', 'অটো TDS চালু') : lang.tr('Auto TDS Off', 'অটো TDS বন্ধ')} • ${lang.tr('Day', 'তারিখ')} ${_salaryDayCtrl.text} • CL ${_clLimitCtrl.text}';

    return PopScope(
      canPop: _allowNextPop || !_isDirty || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isDirty && !_saving) {
          _handleUnsavedExit();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            lang.tr('Profile & Salary Setup', 'প্রোফাইল ও বেতন সেটআপ'),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(height: 1, color: tokens.border),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
            children: [
              ProfilePhotoEditor(
                fullName: _nameCtrl.text,
                designation: _designationCtrl.text,
                organization: _orgNameCtrl.text,
                photoBase64: _photoBase64,
                lang: lang,
                onPhotoChanged: (val) => setState(() {
                  _photoBase64 = val;
                  _isDirty = true;
                }),
              ),
              const SizedBox(height: 14),
              KeyedSubtree(
                key: _personalSectionKey,
                child: ExpandableFormSection(
                  title: lang.tr(
                    'Personal & Employment Info',
                    'ব্যক্তিগত ও চাকরির তথ্য',
                  ),
                  summary: personalSummary,
                  icon: Icons.badge_outlined,
                  expanded: _personalExpanded,
                  hasError: _personalError,
                  onToggle: () =>
                      setState(() => _personalExpanded = !_personalExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr('Full Name', 'পূর্ণ নাম'),
                          prefixIcon: Icon(
                            Icons.person_outline_rounded,
                            color: tokens.primary,
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? lang.tr('Enter name', 'নাম লিখুন')
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: lang.tr('Phone Number', 'মোবাইল নম্বর'),
                          prefixIcon: Icon(
                            Icons.phone_outlined,
                            color: tokens.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _designationCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr('Designation', 'পদবি'),
                          prefixIcon: Icon(
                            Icons.work_outline_rounded,
                            color: tokens.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _orgNameCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr(
                            'Organization Name',
                            'প্রতিষ্ঠানের নাম',
                          ),
                          prefixIcon: Icon(
                            Icons.apartment_rounded,
                            color: tokens.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<OrganizationType>(
                        initialValue: _orgType,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: lang.tr(
                            'Organization Type',
                            'প্রতিষ্ঠানের ধরন',
                          ),
                          prefixIcon: Icon(
                            Icons.account_balance_outlined,
                            color: tokens.primary,
                          ),
                        ),
                        items: OrganizationType.values
                            .map(
                              (e) => DropdownMenuItem(
                                value: e,
                                child: Text(e.label(bn)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _orgType = v;
                              _isDirty = true;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DepartmentSelectorField(
                        value: _department,
                        lang: lang,
                        onChanged: (dept) => setState(() {
                          _department = dept;
                          _isDirty = true;
                        }),
                      ),
                      const SizedBox(height: 12),
                      LocationSelectorField(
                        division: _division,
                        district: _district,
                        upazila: _upazila,
                        lang: lang,
                        onChanged:
                            ({
                              required division,
                              required district,
                              required upazila,
                            }) {
                              setState(() {
                                _division = division;
                                _district = district;
                                _upazila = upazila;
                                _isDirty = true;
                              });
                            },
                      ),
                      const SizedBox(height: 12),
                      RetirementAgeField(
                        initialAge: _retirementAge,
                        isBn: bn,
                        onChanged: (age) => setState(() {
                          _retirementAge = age;
                          _isDirty = true;
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: _datesSectionKey,
                child: ExpandableFormSection(
                  title: lang.tr(
                    'Important Service Dates',
                    'চাকরি ও জন্মতারিখ',
                  ),
                  summary: datesSummary,
                  icon: Icons.event_note_outlined,
                  expanded: _datesExpanded,
                  onToggle: () =>
                      setState(() => _datesExpanded = !_datesExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppDatePickerField(
                        label: lang.tr('Date of Birth', 'জন্মতারিখ'),
                        valueText: BnFormatters.date(_dob, isBn: bn),
                        icon: Icons.cake_outlined,
                        onTap: () => _pickDate(_dob, (d) => _dob = d),
                      ),
                      const SizedBox(height: 10),
                      AppDatePickerField(
                        label: lang.tr(
                          'Joining Date',
                          'চাকরিতে যোগদানের তারিখ',
                        ),
                        valueText: BnFormatters.date(_joiningDate, isBn: bn),
                        icon: Icons.event_available_outlined,
                        onTap: () =>
                            _pickDate(_joiningDate, (d) => _joiningDate = d),
                      ),
                      const SizedBox(height: 10),
                      AppDatePickerField(
                        label: lang.tr(
                          'Last Recreation Leave Date (Optional)',
                          'সর্বশেষ শ্রান্তি বিনোদন ছুটির তারিখ (ঐচ্ছিক)',
                        ),
                        valueText: _lastRecreationDate == null
                            ? lang.tr(
                                'Not set (calculated from joining date)',
                                'সেট করা নেই (যোগদানের তারিখ থেকে হিসাব)',
                              )
                            : BnFormatters.date(_lastRecreationDate!, isBn: bn),
                        icon: Icons.beach_access_outlined,
                        badge: _lastRecreationDate == null
                            ? null
                            : IconButton(
                                tooltip: lang.tr('Clear Date', 'মুছুন'),
                                icon: Icon(
                                  Icons.clear_rounded,
                                  size: 19,
                                  color: tokens.error,
                                ),
                                onPressed: () => setState(() {
                                  _lastRecreationDate = null;
                                  _isDirty = true;
                                }),
                              ),
                        onTap: () => _pickDate(
                          _lastRecreationDate ?? DateTime.now(),
                          (d) => _lastRecreationDate = d,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: _salarySectionKey,
                child: ExpandableFormSection(
                  title: lang.tr(
                    'Pay Scale Grade & Basic Salary',
                    'পে-স্কেল গ্রেড ও মূল বেতন',
                  ),
                  summary: salarySummary,
                  icon: Icons.payments_outlined,
                  expanded: _salaryExpanded,
                  hasError: _salaryError,
                  onToggle: () =>
                      setState(() => _salaryExpanded = !_salaryExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _pickPayGrade(bn),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surfaceMuted,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: tokens.border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: tokens.softTint,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Icon(
                                    Icons.workspace_premium_outlined,
                                    size: 19,
                                    color: tokens.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lang.tr(
                                          'Bangladesh Pay Scale Grade',
                                          'বাংলাদেশ পে-স্কেল গ্রেড',
                                        ),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _payGrade > 0
                                            ? '${gradeObj.title(bn)} (${BnFormatters.taka(gradeObj.startBasic, isBn: bn)} – ${BnFormatters.taka(gradeObj.maxBasic, isBn: bn)})'
                                            : lang.tr(
                                                'Custom / Private Scale',
                                                'কাস্টম / বেসরকারি স্কেল',
                                              ),
                                        style: AppTypography.tabular(
                                          TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: tokens.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: tokens.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (_payGrade > 0) ...[
                        const SizedBox(height: 14),
                        SalaryStepSelector(
                          grade: gradeObj,
                          currentBasic: double.tryParse(_basicCtrl.text) ?? 0,
                          lang: lang,
                          onSelectStage: (stage) => setState(() {
                            _basicCtrl.text = stage.toStringAsFixed(0);
                            _isDirty = true;
                          }),
                        ),
                      ],
                      const SizedBox(height: 14),
                      CurrencyInputField(
                        controller: _basicCtrl,
                        label: lang.tr(
                          'Current Basic Salary (৳)',
                          'বর্তমান মূল বেতন (৳)',
                        ),
                        prefixIcon: Icons.account_balance_wallet_outlined,
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final val = double.tryParse(v?.trim() ?? '');
                          if (val == null || val <= 0) {
                            return lang.tr(
                              'Enter valid basic salary',
                              'সঠিক মূল বেতন লিখুন',
                            );
                          }
                          return null;
                        },
                      ),
                      if (_orgType != OrganizationType.private &&
                          _payGrade > 0) ...[
                        const SizedBox(height: 14),
                        CurrencyInputField(
                          controller: _pre2026BasicCtrl,
                          label: lang.tr(
                            '2015 Scale Basic for HRA (Optional)',
                            'বাড়িভাড়ার ভিত্তি — ২০১৫ স্কেল বেসিক (ঐচ্ছিক)',
                          ),
                          hint: '19460',
                          helperText: lang.tr(
                            'Used until Dec 2027 to calculate old-rule House Rent during 9th Pay Scale transition.',
                            '২০২৭ সালের ডিসেম্বর পর্যন্ত ৯ম পে-স্কেল রূপান্তরকালে পুরোনো নিয়মে বাড়িভাড়া নির্ধারণে ব্যবহৃত হয়।',
                          ),
                          prefixIcon: Icons.history_rounded,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: _allowancesSectionKey,
                child: ExpandableFormSection(
                  title: lang.tr(
                    'Posting Area & Allowances',
                    'কর্মস্থল এলাকা ও ভাতাসমূহ',
                  ),
                  summary: allowancesSummary,
                  icon: Icons.location_on_outlined,
                  expanded: _allowancesExpanded,
                  onToggle: () => setState(
                    () => _allowancesExpanded = !_allowancesExpanded,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PayScaleAllowancesField(
                        postingArea: _postingArea,
                        childrenCount: _childrenCount,
                        payGrade: _payGrade,
                        basicSalary: double.tryParse(_basicCtrl.text) ?? 22000,
                        pre2026Basic: double.tryParse(
                          _pre2026BasicCtrl.text.trim(),
                        ),
                        organizationType: _orgType,
                        medicalAllowance:
                            double.tryParse(_medicalCtrl.text) ?? 1500,
                        customHouseRentPercent:
                            double.tryParse(_houseRentCtrl.text) ?? 45,
                        isBn: bn,
                        onPostingAreaChanged: (area) => setState(() {
                          _postingArea = area;
                          _isDirty = true;
                        }),
                        onChildrenCountChanged: (count) => setState(() {
                          _childrenCount = count;
                          _isDirty = true;
                        }),
                      ),
                      if (_postingArea == PostingArea.custom) ...[
                        const SizedBox(height: 12),
                        CurrencyInputField(
                          controller: _houseRentCtrl,
                          label: lang.tr(
                            'Custom House Rent (%)',
                            'কাস্টম বাড়িভাড়া (%)',
                          ),
                          suffixText: '%',
                          prefixIcon: Icons.percent_rounded,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final medField = CurrencyInputField(
                            controller: _medicalCtrl,
                            label: lang.tr(
                              'Medical Allowance (৳)',
                              'চিকিৎসা ভাতা (৳)',
                            ),
                            prefixIcon: Icons.medical_services_outlined,
                            onChanged: (_) => setState(() {}),
                          );
                          final otherField = CurrencyInputField(
                            controller: _otherAllowanceCtrl,
                            label: lang.tr(
                              'Other Allowance (৳)',
                              'অন্যান্য ভাতা (৳)',
                            ),
                            prefixIcon: Icons.add_card_outlined,
                            onChanged: (_) => setState(() {}),
                          );
                          if (constraints.maxWidth < 360) {
                            return Column(
                              children: [
                                medField,
                                const SizedBox(height: 12),
                                otherField,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: medField),
                              const SizedBox(width: 10),
                              Expanded(child: otherField),
                            ],
                          );
                        },
                      ),
                      if (_payGrade == 0) ...[
                        const SizedBox(height: 12),
                        CurrencyInputField(
                          controller: _customIncRateCtrl,
                          label: lang.tr(
                            'Annual Increment Rate (%)',
                            'বার্ষিক ইনক্রিমেন্ট হার (%)',
                          ),
                          suffixText: '%',
                          prefixIcon: Icons.trending_up_rounded,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LiveSalaryPreviewCard(draftProfile: draft, lang: lang),
              const SizedBox(height: 12),
              KeyedSubtree(
                key: _leaveSectionKey,
                child: ExpandableFormSection(
                  title: lang.tr(
                    'Tax (TDS), Salary Day & Leave Rules',
                    'আয়কর (TDS), বেতনের দিন ও ছুটি',
                  ),
                  summary: leaveSummary,
                  icon: Icons.rule_folder_outlined,
                  expanded: _leaveExpanded,
                  hasError: _leaveError,
                  onToggle: () =>
                      setState(() => _leaveExpanded = !_leaveExpanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Material(
                        color: _autoIncomeTax
                            ? tokens.softTint
                            : tokens.surfaceMuted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          side: BorderSide(
                            color: _autoIncomeTax
                                ? tokens.primary.withValues(alpha: 0.3)
                                : tokens.border,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: SwitchListTile(
                          value: _autoIncomeTax,
                          title: Text(
                            lang.tr(
                              'Auto Monthly Income Tax (TDS)',
                              'স্বয়ংক্রিয় মাসিক আয়কর (TDS) কর্তন',
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            lang.tr(
                              'Automatically calculates monthly NBR tax on payslip if taxable income crosses ৳4,00,000/yr',
                              'বাৎসরিক করযোগ্য আয় ৳৪,০০,০০০ ছাড়ালে পে-স্লিপে স্বয়ংক্রিয়ভাবে আয়কর যুক্ত করবে',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                            ),
                          ),
                          onChanged: (v) => setState(() {
                            _autoIncomeTax = v;
                            _isDirty = true;
                          }),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _salaryDayCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: AppTypography.amount(context, fontSize: 15),
                        decoration: InputDecoration(
                          labelText: lang.tr(
                            'Monthly Salary Day (1-31)',
                            'বেতনের তারিখ (১-৩১)',
                          ),
                          prefixIcon: Icon(
                            Icons.calendar_month_outlined,
                            color: tokens.primary,
                          ),
                        ),
                        validator: (v) {
                          final day = int.tryParse(v?.trim() ?? '');
                          if (day == null || day < 1 || day > 31) {
                            return lang.tr(
                              'Enter a day from 1 to 31',
                              '১ থেকে ৩১-এর মধ্যে দিন লিখুন',
                            );
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _clLimitCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: AppTypography.amount(
                                context,
                                fontSize: 15,
                              ),
                              decoration: InputDecoration(
                                labelText: lang.tr(
                                  'Casual Leave Limit (Days)',
                                  'নৈমিত্তিক ছুটি সীমা (দিন)',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _elBalanceCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: AppTypography.amount(
                                context,
                                fontSize: 15,
                              ),
                              decoration: InputDecoration(
                                labelText: lang.tr(
                                  'Earned Leave Balance (Days)',
                                  'অর্জিত ছুটি জমা (দিন)',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: StickyBottomActionBar(
          summaryLabel: lang.tr('Estimated Gross', 'সম্ভাব্য মোট বেতন'),
          summaryValue: BnFormatters.taka(draftPayslip.grossSalary, isBn: bn),
          primaryLabel: _saving
              ? lang.tr('Saving...', 'সংরক্ষণ হচ্ছে...')
              : lang.tr('Save Changes', 'তথ্য সংরক্ষণ করুন'),
          primaryIcon: Icons.save_rounded,
          isLoading: _saving,
          onPrimaryPressed: _save,
        ),
      ),
    );
  }
}

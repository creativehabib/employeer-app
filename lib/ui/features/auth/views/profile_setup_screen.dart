import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/pay_scale_allowances_field.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/core/widgets/profile_image_crop_dialog.dart';
import 'package:employeer_app/ui/core/widgets/retirement_age_field.dart';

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
  late int _childrenCount;
  late DateTime _dob;
  late DateTime _joiningDate;
  DateTime? _lastRecreationDate;
  late bool _autoIncomeTax;
  String? _photoBase64;
  bool _saving = false;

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
    _houseRentCtrl =
        TextEditingController(text: p.houseRentPercent.toStringAsFixed(1));
    _medicalCtrl =
        TextEditingController(text: p.medicalAllowance.toStringAsFixed(0));
    _otherAllowanceCtrl =
        TextEditingController(text: p.otherAllowance.toStringAsFixed(0));
    _salaryDayCtrl = TextEditingController(text: '${p.salaryDayOfMonth}');
    _clLimitCtrl = TextEditingController(text: '${p.casualLeaveLimit}');
    _elBalanceCtrl =
        TextEditingController(text: '${p.earnedLeaveBalanceDays}');
    _customIncRateCtrl =
        TextEditingController(text: p.customIncrementRate.toStringAsFixed(1));

    _orgType = p.organizationType;
    _payGrade = p.payGrade;
    _retirementAge = p.retirementAge;
    _postingArea = p.postingArea;
    _childrenCount = p.childrenCount;
    _dob = p.dateOfBirth;
    _joiningDate = p.joiningDate;
    _lastRecreationDate = p.lastRecreationLeaveDate;
    _autoIncomeTax = p.autoIncomeTax;
    _photoBase64 = p.photoBase64;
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
      setState(() => onSelected(picked));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final preBasic = double.tryParse(_pre2026BasicCtrl.text.trim());
      final currentBasic = double.tryParse(_basicCtrl.text) ?? 22000;
      final updated = widget.profile.copyWith(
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
        childrenCount: _childrenCount,
        createdAt: widget.profile.createdAt ?? DateTime.now(),
        houseRentPercent: BdPayScaleData.calculateHouseRent(
          basicSalary: (preBasic != null && preBasic > 0) ? preBasic : currentBasic,
          area: _postingArea,
          payGrade: _payGrade,
          asOf: DateTime.now(),
          customPercent: double.tryParse(_houseRentCtrl.text) ?? 45,
        ).percent,
        medicalAllowance: double.tryParse(_medicalCtrl.text) ?? 1500,
        otherAllowance: double.tryParse(_otherAllowanceCtrl.text) ?? 0,
        customIncrementRate: double.tryParse(_customIncRateCtrl.text) ?? 5,
        salaryDayOfMonth:
            (int.tryParse(_salaryDayCtrl.text) ?? 1).clamp(1, 31),
        casualLeaveLimit: int.tryParse(_clLimitCtrl.text) ?? 20,
        earnedLeaveBalanceDays: int.tryParse(_elBalanceCtrl.text) ?? 0,
        autoIncomeTax: _autoIncomeTax,
        photoBase64: _photoBase64,
        clearPhotoBase64: _photoBase64 == null || _photoBase64!.isEmpty,
      );
      final saveRes = await widget.onSave(updated);
      String? cloudErr;
      if (saveRes is ({bool syncedToCloud, String? cloudError})) {
        cloudErr = saveRes.cloudError;
      }
      if (mounted) {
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
                        'ফোনে সেভ হয়েছে, কিন্তু Firebase সার্ভারে যায়নি: $cloudErr',
                      )
                    : lang.tr(
                        'Profile & salary settings saved',
                        'প্রোফাইল ও বেতন সেটিংস সংরক্ষিত হয়েছে',
                      ),
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.languageController;
    final bn = lang.isBn;
    final gradeObj = BdPayScaleData.gradeByNumber(_payGrade);

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.tr('Profile & Salary Setup', 'প্রোফাইল ও বেতন সেটআপ')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    ProfileAvatar(
                      fullName: _nameCtrl.text,
                      photoBase64: _photoBase64,
                      radius: 32,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr('Profile Photo', 'প্রোফাইল ছবি'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () async {
                                  final picked = await AppUpdateService
                                      .pickProfileImageBase64();
                                  if (picked == null || !context.mounted) return;
                                  final bytes = base64Decode(picked);
                                  final cropped =
                                      await showProfileImageCropDialog(
                                    context,
                                    imageBytes: bytes,
                                    lang: lang,
                                  );
                                  if (cropped != null && mounted) {
                                    setState(() => _photoBase64 = cropped);
                                  }
                                },
                                icon: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  lang.tr('Choose & Crop', 'ছবি বাছাই ও ক্রপ'),
                                ),
                              ),
                              if (_photoBase64 != null &&
                                  _photoBase64!.isNotEmpty)
                                TextButton(
                                  onPressed: () =>
                                      setState(() => _photoBase64 = null),
                                  child: Text(lang.tr('Remove', 'মুছুন')),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _sectionTitle(
              lang.tr('Personal & Employment Info', 'ব্যক্তিগত ও চাকরির তথ্য'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _nameCtrl,
              decoration:
                  InputDecoration(labelText: lang.tr('Full Name', 'পূর্ণ নাম')),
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
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _designationCtrl,
              decoration:
                  InputDecoration(labelText: lang.tr('Designation', 'পদবি')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _orgNameCtrl,
              decoration: InputDecoration(
                labelText: lang.tr('Organization Name', 'প্রতিষ্ঠানের নাম'),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<OrganizationType>(
              initialValue: _orgType,
              decoration: InputDecoration(
                labelText: lang.tr('Organization Type', 'প্রতিষ্ঠানের ধরন'),
              ),
              items: OrganizationType.values
                  .map(
                    (e) =>
                        DropdownMenuItem(value: e, child: Text(e.label(bn))),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _orgType = v);
              },
            ),
            const SizedBox(height: 12),
            RetirementAgeField(
              initialAge: _retirementAge,
              isBn: bn,
              onChanged: (age) => setState(() => _retirementAge = age),
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppTheme.borderSubtle),
              ),
              leading: const Icon(Icons.cake_outlined),
              title: Text(lang.tr('Date of Birth', 'জন্মতারিখ')),
              subtitle: Text(BnFormatters.date(_dob, isBn: bn)),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: () => _pickDate(_dob, (d) => _dob = d),
            ),
            const SizedBox(height: 10),
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppTheme.borderSubtle),
              ),
              leading: const Icon(Icons.event_available_outlined),
              title: Text(lang.tr('Joining Date', 'চাকরিতে যোগদানের তারিখ')),
              subtitle: Text(BnFormatters.date(_joiningDate, isBn: bn)),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: () => _pickDate(_joiningDate, (d) => _joiningDate = d),
            ),
            const SizedBox(height: 10),
            ListTile(
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppTheme.borderSubtle),
              ),
              leading: const Icon(Icons.beach_access_outlined),
              title: Text(
                lang.tr(
                  'Last Recreation Leave Date (Optional)',
                  'সর্বশেষ শ্রান্তি বিনোদন ছুটির তারিখ (ঐচ্ছিক)',
                ),
              ),
              subtitle: Text(
                _lastRecreationDate == null
                    ? lang.tr(
                        'Not set (calculated from joining date)',
                        'সেট করা নেই (যোগদানের তারিখ থেকে হিসাব হবে)',
                      )
                    : BnFormatters.date(_lastRecreationDate!, isBn: bn),
              ),
              trailing: _lastRecreationDate == null
                  ? const Icon(Icons.edit_calendar_outlined)
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () =>
                          setState(() => _lastRecreationDate = null),
                    ),
              onTap: () => _pickDate(
                _lastRecreationDate ?? DateTime.now(),
                (d) => _lastRecreationDate = d,
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle(
              lang.tr('Salary & Pay Scale Setup', 'বেতন ও পে-স্কেল সেটআপ'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _payGrade,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: lang.tr(
                  'Bangladesh Pay Scale Grade',
                  'বাংলাদেশ পে-স্কেল গ্রেড',
                ),
              ),
              items: [
                ...BdPayScaleData.grades.map(
                  (g) => DropdownMenuItem(
                    value: g.grade,
                    child: Text(
                      '${g.title(bn)} (${BnFormatters.taka(g.startBasic, isBn: bn)} - ${BnFormatters.taka(g.maxBasic, isBn: bn)})',
                    ),
                  ),
                ),
                DropdownMenuItem(
                  value: 0,
                  child: Text(
                    lang.tr(
                      'Custom / Private Scale',
                      'কাস্টম / বেসরকারি স্কেল',
                    ),
                  ),
                ),
              ],
              onChanged: (g) {
                if (g == null) return;
                setState(() {
                  _payGrade = g;
                  if (g > 0) {
                    _basicCtrl.text = BdPayScaleData.gradeByNumber(g)
                        .startBasic
                        .toStringAsFixed(0);
                  }
                });
              },
            ),
            if (_payGrade > 0) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: gradeObj.stages.take(8).map((stage) {
                  final selected =
                      (double.tryParse(_basicCtrl.text) ?? 0).round() ==
                          stage.round();
                  return ChoiceChip(
                    label: Text(BnFormatters.taka(stage, isBn: bn)),
                    selected: selected,
                    onSelected: (_) => setState(
                      () => _basicCtrl.text = stage.toStringAsFixed(0),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _basicCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: lang.tr('Current Basic Salary (৳)', 'বর্তমান মূল বেতন (৳)'),
              ),
            ),
            if (_orgType != OrganizationType.private && _payGrade > 0) ...[
              const SizedBox(height: 12),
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
            ],
            const SizedBox(height: 12),
            PayScaleAllowancesField(
              postingArea: _postingArea,
              childrenCount: _childrenCount,
              payGrade: _payGrade,
              basicSalary: double.tryParse(_basicCtrl.text) ?? 22000,
              pre2026Basic: double.tryParse(_pre2026BasicCtrl.text.trim()),
              organizationType: _orgType,
              medicalAllowance: double.tryParse(_medicalCtrl.text) ?? 1500,
              customHouseRentPercent:
                  double.tryParse(_houseRentCtrl.text) ?? 45,
              isBn: bn,
              onPostingAreaChanged: (area) =>
                  setState(() => _postingArea = area),
              onChildrenCountChanged: (count) =>
                  setState(() => _childrenCount = count),
            ),
            if (_postingArea == PostingArea.custom) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _houseRentCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: lang.tr('Custom House Rent (%)', 'বাড়িভাড়া (%)'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _medicalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: lang.tr('Medical (৳)', 'চিকিৎসা ভাতা (৳)'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _otherAllowanceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: lang.tr('Other (৳)', 'অন্যান্য ভাতা (৳)'),
                    ),
                  ),
                ),
              ],
            ),
            if (_payGrade == 0) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _customIncRateCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: lang.tr(
                    'Annual Increment Rate (%)',
                    'বার্ষিক ইনক্রিমেন্ট হার (%)',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                value: _autoIncomeTax,
                title: Text(
                  lang.tr(
                    'Auto Monthly Income Tax (TDS)',
                    'স্বয়ংক্রিয় মাসিক আয়কর (TDS) কর্তন',
                  ),
                ),
                subtitle: Text(
                  lang.tr(
                    'Automatically calculates monthly NBR tax on payslip if taxable income crosses ৳4,00,000/yr',
                    'বাৎসরিক করযোগ্য আয় ৳৪,০০,০০০ ছাড়ালে পে-স্লিপে স্বয়ংক্রিয়ভাবে আয়কর যুক্ত করবে',
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
                onChanged: (v) => setState(() => _autoIncomeTax = v),
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle(
              lang.tr('Leave & Reminder Settings', 'ছুটি ও রিমাইন্ডার সেটিংস'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _salaryDayCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: lang.tr(
                  'Monthly Salary Day (1-31)',
                  'বেতনের তারিখ (১-৩১)',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _clLimitCtrl,
                    keyboardType: TextInputType.number,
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
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_rounded),
              label: Text(
                _saving
                    ? lang.tr('Saving...', 'সংরক্ষণ হচ্ছে...')
                    : lang.tr('Save Changes', 'তথ্য সংরক্ষণ করুন'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryDeep,
          ),
    );
  }
}

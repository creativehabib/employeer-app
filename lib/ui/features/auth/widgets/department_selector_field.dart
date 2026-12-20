import 'package:flutter/material.dart';

import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

class StandardDepartment {
  const StandardDepartment({
    required this.nameEn,
    required this.nameBn,
    required this.icon,
  });

  final String nameEn;
  final String nameBn;
  final IconData icon;

  String label(bool isBn) => isBn ? nameBn : nameEn;
}

/// Curated Bangladesh department selector with search + "Other (Custom)" fallback
/// so colleagues consistently pick standardized names for accurate Community matching.
class DepartmentSelectorField extends StatelessWidget {
  const DepartmentSelectorField({
    super.key,
    required this.value,
    required this.lang,
    required this.onChanged,
  });

  final String value;
  final LanguageController lang;
  final ValueChanged<String> onChanged;

  static const List<StandardDepartment> departments = [
    StandardDepartment(
      nameEn: 'Administration / General',
      nameBn: 'প্রশাসন / সাধারণ',
      icon: Icons.admin_panel_settings_outlined,
    ),
    StandardDepartment(
      nameEn: 'Accounts & Finance',
      nameBn: 'হিসাব ও অর্থ',
      icon: Icons.account_balance_wallet_outlined,
    ),
    StandardDepartment(
      nameEn: 'IT / MIS / ICT',
      nameBn: 'আইটি / এমআইএস / আইসিটি',
      icon: Icons.computer_outlined,
    ),
    StandardDepartment(
      nameEn: 'Human Resources (HR)',
      nameBn: 'মানবসম্পদ (HR)',
      icon: Icons.badge_outlined,
    ),
    StandardDepartment(
      nameEn: 'Operations / Field',
      nameBn: 'অপারেশন / মাঠ পর্যায়',
      icon: Icons.work_outline_rounded,
    ),
    StandardDepartment(
      nameEn: 'Engineering / Technical',
      nameBn: 'প্রকৌশল / কারিগরি',
      icon: Icons.engineering_outlined,
    ),
    StandardDepartment(
      nameEn: 'Education / Teaching',
      nameBn: 'শিক্ষা / শিক্ষকতা',
      icon: Icons.school_outlined,
    ),
    StandardDepartment(
      nameEn: 'Health / Medical',
      nameBn: 'স্বাস্থ্য / চিকিৎসা',
      icon: Icons.local_hospital_outlined,
    ),
    StandardDepartment(
      nameEn: 'Legal & Audit',
      nameBn: 'আইন ও অডিট',
      icon: Icons.gavel_outlined,
    ),
    StandardDepartment(
      nameEn: 'Planning & Development',
      nameBn: 'পরিকল্পনা ও উন্নয়ন',
      icon: Icons.insights_outlined,
    ),
    StandardDepartment(
      nameEn: 'Procurement / Logistics',
      nameBn: 'ক্রয় ও লজিস্টিকস',
      icon: Icons.inventory_2_outlined,
    ),
    StandardDepartment(
      nameEn: 'Customer Service / Branch',
      nameBn: 'গ্রাহক সেবা / শাখা',
      icon: Icons.support_agent_outlined,
    ),
    StandardDepartment(
      nameEn: 'Sales & Marketing',
      nameBn: 'বিক্রয় ও বিপণন',
      icon: Icons.campaign_outlined,
    ),
    StandardDepartment(
      nameEn: 'Security & Maintenance',
      nameBn: 'নিরাপত্তা ও রক্ষণাবেক্ষণ',
      icon: Icons.security_outlined,
    ),
  ];

  Future<void> _openPicker(BuildContext context) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DepartmentPickerSheet(selectedValue: value, lang: lang),
    );
    if (chosen != null) {
      onChanged(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bn = lang.isBn;
    final tokens = context.tokens;
    final hasValue = value.trim().isNotEmpty;
    final matched = departments
        .where((d) => d.nameEn.toLowerCase() == value.trim().toLowerCase())
        .firstOrNull;
    final displayText = hasValue
        ? (matched?.label(bn) ?? value.trim())
        : lang.tr('Select department', 'ডিপার্টমেন্ট নির্বাচন করুন');

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasValue
                ? tokens.primary.withValues(alpha: 0.45)
                : tokens.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              matched?.icon ?? Icons.apartment_outlined,
              size: 19,
              color: hasValue ? tokens.primary : tokens.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.tr(
                      'Department / Branch (Optional)',
                      'ডিপার্টমেন্ট / শাখা (ঐচ্ছিক)',
                    ),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    displayText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
                      color: hasValue
                          ? tokens.textPrimary
                          : tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 19,
              color: tokens.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _DepartmentPickerSheet extends StatefulWidget {
  const _DepartmentPickerSheet({
    required this.selectedValue,
    required this.lang,
  });

  final String selectedValue;
  final LanguageController lang;

  @override
  State<_DepartmentPickerSheet> createState() => _DepartmentPickerSheetState();
}

class _DepartmentPickerSheetState extends State<_DepartmentPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCustomDialog() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _CustomDepartmentDialog(
        initialValue: widget.selectedValue,
        lang: widget.lang,
      ),
    );
    if (result != null && result.isNotEmpty && mounted) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? DepartmentSelectorField.departments
        : DepartmentSelectorField.departments
              .where(
                (d) =>
                    d.nameEn.toLowerCase().contains(q) || d.nameBn.contains(q),
              )
              .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.9,
      expand: false,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.tr(
                    'Select Department / Branch',
                    'ডিপার্টমেন্ট / শাখা নির্বাচন করুন',
                  ),
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    hintText: lang.tr(
                      'Search department...',
                      'ডিপার্টমেন্ট খুঁজুন...',
                    ),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: filtered.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 2),
              itemBuilder: (ctx, idx) {
                if (idx == filtered.length) {
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(
                      Icons.edit_note_rounded,
                      color: tokens.primary,
                    ),
                    title: Text(
                      lang.tr(
                        'Other (Enter custom department)',
                        'অন্যান্য (নিজে লিখুন)',
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: tokens.primary,
                      ),
                    ),
                    onTap: _openCustomDialog,
                  );
                }
                final d = filtered[idx];
                final active =
                    widget.selectedValue.trim().toLowerCase() ==
                    d.nameEn.toLowerCase();
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selected: active,
                  selectedTileColor: tokens.softTint,
                  leading: Icon(
                    d.icon,
                    size: 20,
                    color: active ? tokens.primary : tokens.textSecondary,
                  ),
                  title: Text(
                    d.label(bn),
                    style: TextStyle(
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(bn ? d.nameEn : d.nameBn),
                  trailing: active
                      ? Icon(Icons.check_circle_rounded, color: tokens.primary)
                      : null,
                  onTap: () => Navigator.of(ctx).pop(d.nameEn),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomDepartmentDialog extends StatefulWidget {
  const _CustomDepartmentDialog({
    required this.initialValue,
    required this.lang,
  });

  final String initialValue;
  final LanguageController lang;

  @override
  State<_CustomDepartmentDialog> createState() =>
      _CustomDepartmentDialogState();
}

class _CustomDepartmentDialogState extends State<_CustomDepartmentDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    return AlertDialog(
      title: Text(lang.tr('Custom Department', 'কাস্টম ডিপার্টমেন্ট')),
      content: TextField(
        controller: _ctrl,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: lang.tr('Department / Branch Name', 'ডিপার্টমেন্টের নাম'),
          hintText: lang.tr('e.g. Research & Dev', 'যেমন: গবেষণা ও উন্নয়ন'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(lang.tr('Cancel', 'বাতিল')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: Text(lang.tr('Save', 'সংরক্ষণ')),
        ),
      ],
    );
  }
}

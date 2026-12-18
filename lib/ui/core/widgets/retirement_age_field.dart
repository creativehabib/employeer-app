import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../bn_formatters.dart';

class RetirementAgeField extends StatefulWidget {
  const RetirementAgeField({
    super.key,
    required this.initialAge,
    required this.isBn,
    required this.onChanged,
  });

  final int initialAge;
  final bool isBn;
  final ValueChanged<int> onChanged;

  @override
  State<RetirementAgeField> createState() => _RetirementAgeFieldState();
}

class _RetirementAgeFieldState extends State<RetirementAgeField> {
  static const List<int> _presetAges = [59, 60, 65];

  late int _dropdownValue;
  late final TextEditingController _customCtrl;

  @override
  void initState() {
    super.initState();
    _dropdownValue = _presetAges.contains(widget.initialAge)
        ? widget.initialAge
        : -1;
    _customCtrl = TextEditingController(text: '${widget.initialAge}');
  }

  @override
  void didUpdateWidget(covariant RetirementAgeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialAge != widget.initialAge &&
        _presetAges.contains(widget.initialAge)) {
      _dropdownValue = widget.initialAge;
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bn = widget.isBn;
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int>(
          initialValue: _dropdownValue,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: bn
                ? 'অবসরের বয়সসীমা (চাকরিকাল)'
                : 'Retirement Age Limit (Years)',
            prefixIcon: Icon(Icons.event_repeat_rounded, color: tokens.primary),
          ),
          items: [
            DropdownMenuItem(
              value: 59,
              child: Text(
                bn
                    ? '৫৯ বছর (সাধারণ সরকারি নিয়ম)'
                    : '59 Years (Standard Govt. Service)',
              ),
            ),
            DropdownMenuItem(
              value: 60,
              child: Text(
                bn
                    ? '৬০ বছর (বিশেষ প্রতিষ্ঠান / মুক্তিযোদ্ধা)'
                    : '60 Years (Special Org / Freedom Fighter)',
              ),
            ),
            DropdownMenuItem(
              value: 65,
              child: Text(
                bn
                    ? '৬৫ বছর (বিশ্ববিদ্যালয় / বিশেষায়িত)'
                    : '65 Years (University / Specialized)',
              ),
            ),
            DropdownMenuItem(
              value: -1,
              child: Text(
                bn ? 'অন্যান্য (নিজে বয়স লিখুন)' : 'Custom (Enter Age)',
              ),
            ),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => _dropdownValue = value);
            if (value > 0) {
              _customCtrl.text = '$value';
              widget.onChanged(value);
            } else {
              final custom = int.tryParse(_customCtrl.text.trim()) ?? 59;
              widget.onChanged(custom.clamp(40, 75));
            }
          },
        ),
        if (_dropdownValue == -1) ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: _customCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppTypography.amount(context, fontSize: 15),
            decoration: InputDecoration(
              labelText: bn
                  ? 'কাস্টম অবসরের বয়স (${BnFormatters.number(40, isBn: true)}-${BnFormatters.number(75, isBn: true)} বছর)'
                  : 'Custom Retirement Age (40-75 yrs)',
              prefixIcon: Icon(Icons.edit_outlined, color: tokens.primary),
            ),
            validator: (v) {
              final parsed = int.tryParse(v?.trim() ?? '');
              if (parsed == null || parsed < 40 || parsed > 75) {
                return bn
                    ? '৪০ থেকে ৭৫-এর মধ্যে বয়স লিখুন'
                    : 'Enter an age between 40 and 75';
              }
              return null;
            },
            onChanged: (v) {
              final parsed = int.tryParse(v.trim());
              if (parsed != null && parsed >= 40 && parsed <= 75) {
                widget.onChanged(parsed);
              }
            },
          ),
        ],
      ],
    );
  }
}

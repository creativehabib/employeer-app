import 'package:flutter/material.dart';
import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';

class PayScaleAllowancesField extends StatelessWidget {
  const PayScaleAllowancesField({
    super.key,
    required this.postingArea,
    required this.childrenCount,
    required this.payGrade,
    required this.basicSalary,
    this.pre2026Basic,
    required this.organizationType,
    required this.medicalAllowance,
    required this.customHouseRentPercent,
    this.isPre2026Base = false,
    required this.isBn,
    required this.onPostingAreaChanged,
    required this.onChildrenCountChanged,
  });

  final PostingArea postingArea;
  final int childrenCount;
  final int payGrade;
  final double basicSalary;
  final double? pre2026Basic;
  final OrganizationType organizationType;
  final double medicalAllowance;
  final double customHouseRentPercent;
  final bool isPre2026Base;
  final bool isBn;
  final ValueChanged<PostingArea> onPostingAreaChanged;
  final ValueChanged<int> onChildrenCountChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final phased = BdPayScaleData.phased2026Breakdown(
      base2015Basic: basicSalary,
      payGrade: payGrade,
      organizationType: organizationType,
      asOf: now,
      anchorDate: isPre2026Base ? DateTime(2025, 6, 30) : now,
      pre2026Basic: pre2026Basic,
    );
    final double allowanceBase;
    if (organizationType != OrganizationType.private &&
        payGrade > 0 &&
        now.isBefore(DateTime(2028, 1, 1))) {
      if (pre2026Basic != null && pre2026Basic! > 0) {
        allowanceBase = pre2026Basic!;
      } else {
        allowanceBase =
            ((phased.effectiveBasic / phased.phaseFactor) / 10).round() * 10.0;
      }
    } else {
      allowanceBase = phased.effectiveBasic;
    }
    final hra = BdPayScaleData.calculateHouseRent(
      basicSalary: allowanceBase,
      area: postingArea,
      payGrade: payGrade,
      asOf: now,
      customPercent: customHouseRentPercent,
    );
    final edu = BdPayScaleData.educationAllowance(childrenCount);
    final medical = BdPayScaleData.medicalAllowanceFor(
      configuredAmount: medicalAllowance,
      payGrade: payGrade,
      organizationType: organizationType,
      asOf: now,
    );
    final mobile = BdPayScaleData.mobileAllowanceFor(
      payGrade: payGrade,
      organizationType: organizationType,
      asOf: now,
    );
    final tiffin = organizationType == OrganizationType.private
        ? 0.0
        : BdPayScaleData.tiffinAllowance(payGrade);
    final gross =
        phased.effectiveBasic + hra.amount + medical + mobile + edu + tiffin;
    final primary = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<PostingArea>(
          initialValue: postingArea,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: isBn
                ? 'কর্মস্থলের এলাকা (বাড়িভাড়া স্বয়ংক্রিয় হিসাব)'
                : 'Posting Area (Auto House Rent)',
            prefixIcon: const Icon(Icons.location_city_rounded),
          ),
          items: PostingArea.values
              .map(
                (a) => DropdownMenuItem(
                  value: a,
                  child: Text(a.label(isBn)),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onPostingAreaChanged(v);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: childrenCount.clamp(0, 2),
          isExpanded: true,
          decoration: InputDecoration(
            labelText: isBn
                ? 'সন্তানের সংখ্যা (শিক্ষা সহায়ক ভাতা)'
                : 'Number of Children (Education Allowance)',
            prefixIcon: const Icon(Icons.family_restroom_rounded),
          ),
          items: [
            DropdownMenuItem(
              value: 0,
              child: Text(
                isBn ? 'সন্তান নেই (৳০)' : 'No Children (৳0)',
              ),
            ),
            DropdownMenuItem(
              value: 1,
              child: Text(
                isBn ? '১ জন সন্তান (+৳৫০০/মাস)' : '1 Child (+৳500/mo)',
              ),
            ),
            DropdownMenuItem(
              value: 2,
              child: Text(
                isBn ? '২ বা ততোধিক সন্তান (+৳১,০০০/মাস)' : '2+ Children (+৳1,000/mo)',
              ),
            ),
          ],
          onChanged: (v) {
            if (v != null) onChildrenCountChanged(v);
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: primary.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isBn
                    ? 'স্বয়ংক্রিয় পে-স্কেল ভাতা প্রিভিউ:'
                    : 'Auto-Calculated Pay Scale Breakdown:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (organizationType != OrganizationType.private && payGrade > 0)
                    Text(
                      '${isBn ? 'কার্যকর বেসিক (৯ম স্কেল ধাপ ${BnFormatters.number(phased.phaseNumber)})' : 'Effective Basic (Phase ${phased.phaseNumber})'}: ${BnFormatters.taka(phased.effectiveBasic, isBn: isBn)}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  Text(
                    '${isBn ? 'বাড়িভাড়া' : 'House Rent'} (${BnFormatters.number(hra.percent, isBn: isBn)}%): ${BnFormatters.taka(hra.amount, isBn: isBn)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    '${isBn ? 'চিকিৎসা' : 'Medical'}: ${BnFormatters.taka(medicalAllowance, isBn: isBn)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (edu > 0)
                    Text(
                      '${isBn ? 'শিক্ষা' : 'Education'}: ${BnFormatters.taka(edu, isBn: isBn)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  if (tiffin > 0)
                    Text(
                      '${isBn ? 'টিফিন' : 'Tiffin'}: ${BnFormatters.taka(tiffin, isBn: isBn)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
              const Divider(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isBn ? 'সম্ভাব্য মোট বেতন (Gross):' : 'Estimated Gross Salary:',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    BnFormatters.taka(gross, isBn: isBn),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

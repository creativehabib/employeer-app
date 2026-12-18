import 'package:flutter/material.dart';
import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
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
    final tokens = context.tokens;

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
            prefixIcon: Icon(
              Icons.location_city_rounded,
              color: tokens.primary,
            ),
          ),
          items: PostingArea.values
              .map(
                (a) => DropdownMenuItem(value: a, child: Text(a.label(isBn))),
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
            prefixIcon: Icon(
              Icons.family_restroom_rounded,
              color: tokens.primary,
            ),
          ),
          items: [
            DropdownMenuItem(
              value: 0,
              child: Text(isBn ? 'সন্তান নেই (৳০)' : 'No Children (৳0)'),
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
                isBn
                    ? '২ বা ততোধিক সন্তান (+৳১,০০০/মাস)'
                    : '2+ Children (+৳1,000/mo)',
              ),
            ),
          ],
          onChanged: (v) {
            if (v != null) onChildrenCountChanged(v);
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tokens.softTint,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.primary.withValues(alpha: 0.24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_graph_rounded,
                    size: 16,
                    color: tokens.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isBn
                          ? 'স্বয়ংক্রিয় পে-স্কেল ভাতা প্রিভিউ'
                          : 'Auto-Calculated Pay Scale Breakdown',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.deep,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (organizationType != OrganizationType.private && payGrade > 0)
                _BreakdownLine(
                  label: isBn
                      ? 'কার্যকর বেসিক (ধাপ ${BnFormatters.number(phased.phaseNumber)})'
                      : 'Effective Basic (Phase ${phased.phaseNumber})',
                  value: BnFormatters.taka(phased.effectiveBasic, isBn: isBn),
                ),
              _BreakdownLine(
                label:
                    '${isBn ? 'বাড়িভাড়া' : 'House Rent'} (${BnFormatters.number(hra.percent, isBn: isBn)}%)',
                value: BnFormatters.taka(hra.amount, isBn: isBn),
              ),
              _BreakdownLine(
                label: isBn ? 'চিকিৎসা ভাতা' : 'Medical Allowance',
                value: BnFormatters.taka(medical, isBn: isBn),
              ),
              if (edu > 0)
                _BreakdownLine(
                  label: isBn ? 'শিক্ষা সহায়ক ভাতা' : 'Education Allowance',
                  value: BnFormatters.taka(edu, isBn: isBn),
                ),
              if (mobile > 0)
                _BreakdownLine(
                  label: isBn ? 'মোবাইল ভাতা' : 'Mobile Allowance',
                  value: BnFormatters.taka(mobile, isBn: isBn),
                ),
              if (tiffin > 0)
                _BreakdownLine(
                  label: isBn ? 'টিফিন ভাতা' : 'Tiffin Allowance',
                  value: BnFormatters.taka(tiffin, isBn: isBn),
                ),
              Divider(height: 16, color: tokens.primary.withValues(alpha: 0.2)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      isBn
                          ? 'সম্ভাব্য মোট বেতন (Gross)'
                          : 'Estimated Gross Salary',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    BnFormatters.taka(gross, isBn: isBn),
                    style: AppTypography.amount(
                      context,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: tokens.primary,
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

class _BreakdownLine extends StatelessWidget {
  const _BreakdownLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
            ),
          ),
          Text(
            value,
            style: AppTypography.amount(
              context,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

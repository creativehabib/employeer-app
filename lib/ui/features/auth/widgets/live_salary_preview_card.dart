import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/monthly_payslip.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';

class LiveSalaryPreviewCard extends StatelessWidget {
  const LiveSalaryPreviewCard({
    super.key,
    required this.draftProfile,
    required this.lang,
  });

  final EmployeeProfile draftProfile;
  final LanguageController lang;

  @override
  Widget build(BuildContext context) {
    final bn = lang.isBn;
    final tokens = context.tokens;
    final payslip = ServiceCalculator.buildPayslip(
      profile: draftProfile,
      deductions: const [],
      loans: const [],
      isBn: bn,
    );
    final phase = BdPayScaleData.phased2026Multiplier(
      payGrade: draftProfile.payGrade,
      organizationType: draftProfile.organizationType,
      asOf: DateTime.now(),
    );
    final autoTaxLine = payslip.deductionLines.firstWhere(
      (d) => d.amount > 0,
      orElse: () => const PayslipLineItem(label: '', amount: 0),
    );

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: AppSurfaceCard(
        backgroundColor: tokens.surface,
        borderColor: tokens.primary.withValues(alpha: 0.25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tokens.softTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                    color: tokens.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.tr('Live Salary Preview', 'লাইভ বেতন প্রিভিউ'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: tokens.textPrimary,
                        ),
                      ),
                      Text(
                        draftProfile.organizationType !=
                                    OrganizationType.private &&
                                draftProfile.payGrade > 0
                            ? lang.tr(
                                '9th Pay Scale • Phase ${phase.phaseNumber}',
                                '৯ম পে-স্কেল • ধাপ ${BnFormatters.number(phase.phaseNumber)}',
                              )
                            : lang.tr(
                                'Monthly gross calculation',
                                'মাসিক মোট বেতনের হিসাব',
                              ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: BnFormatters.taka(payslip.grossSalary, isBn: bn),
                  tone: AppStatusTone.success,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _PreviewRow(
              label: lang.tr('Effective Basic Salary', 'কার্যকর মূল বেতন'),
              amount: payslip.basicSalary,
              bn: bn,
              isHighlighted: true,
            ),
            _PreviewRow(
              label:
                  '${lang.tr('House Rent', 'বাড়িভাড়া')} (${BnFormatters.number(payslip.houseRentPercent, isBn: bn)}%)',
              amount: payslip.houseRentAllowance,
              bn: bn,
            ),
            _PreviewRow(
              label: lang.tr('Medical Allowance', 'চিকিৎসা ভাতা'),
              amount: payslip.medicalAllowance,
              bn: bn,
            ),
            if (payslip.educationAllowance > 0)
              _PreviewRow(
                label: lang.tr('Education Allowance', 'শিক্ষা সহায়ক ভাতা'),
                amount: payslip.educationAllowance,
                bn: bn,
              ),
            if (payslip.tiffinAllowance > 0)
              _PreviewRow(
                label: lang.tr('Tiffin Allowance', 'টিফিন ভাতা'),
                amount: payslip.tiffinAllowance,
                bn: bn,
              ),
            if (payslip.mobileAllowance > 0)
              _PreviewRow(
                label: lang.tr('Mobile Allowance', 'মোবাইল ভাতা'),
                amount: payslip.mobileAllowance,
                bn: bn,
              ),
            if (payslip.specialBenefitAllowance > 0)
              _PreviewRow(
                label: lang.tr('Special Benefit', 'বিশেষ সুবিধা'),
                amount: payslip.specialBenefitAllowance,
                bn: bn,
              ),
            if (payslip.otherAllowance > 0)
              _PreviewRow(
                label: lang.tr('Other Allowance', 'অন্যান্য ভাতা'),
                amount: payslip.otherAllowance,
                bn: bn,
              ),
            Divider(height: 18, color: tokens.border),
            Row(
              children: [
                Expanded(
                  child: Text(
                    lang.tr('Monthly Gross Total', 'মাসিক মোট প্রাপ্য (Gross)'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                Text(
                  BnFormatters.taka(payslip.grossSalary, isBn: bn),
                  style: AppTypography.amount(
                    context,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: tokens.primary,
                  ),
                ),
              ],
            ),
            if (autoTaxLine.amount > 0) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      lang.tr(
                        'Est. Auto Monthly TDS Tax',
                        'সম্ভাব্য মাসিক স্বয়ংক্রিয় আয়কর (TDS)',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '-${BnFormatters.taka(autoTaxLine.amount, isBn: bn)}',
                    style: AppTypography.amount(
                      context,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.error,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.label,
    required this.amount,
    required this.bn,
    this.isHighlighted = false,
  });

  final String label;
  final double amount;
  final bool bn;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isHighlighted ? FontWeight.w600 : FontWeight.w500,
                color: isHighlighted
                    ? tokens.textPrimary
                    : tokens.textSecondary,
              ),
            ),
          ),
          Text(
            BnFormatters.taka(amount, isBn: bn),
            style: AppTypography.amount(
              context,
              fontSize: 13,
              fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

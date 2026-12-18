import 'package:flutter/material.dart';

import 'package:employeer_app/domain/models/pay_scale_grade.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';

class SalaryStepSelector extends StatelessWidget {
  const SalaryStepSelector({
    super.key,
    required this.grade,
    required this.currentBasic,
    required this.lang,
    required this.onSelectStage,
  });

  final PayScaleGrade grade;
  final double currentBasic;
  final LanguageController lang;
  final ValueChanged<double> onSelectStage;

  void _openAllStepsSheet(BuildContext context) {
    final bn = lang.isBn;
    final tokens = context.tokens;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${grade.title(bn)} — ${lang.tr('All Pay Steps', 'সকল বেতন ধাপ')}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                lang.tr(
                  'Tap any step to apply it directly to your Basic Salary.',
                  'যেকোনো ধাপে ট্যাপ করে আপনার মূল বেতনে সেট করুন।',
                ),
                style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  controller: scrollCtrl,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.6,
                  ),
                  itemCount: grade.stages.length,
                  itemBuilder: (_, index) {
                    final stage = grade.stages[index];
                    final selected = currentBasic.round() == stage.round();
                    return InkWell(
                      onTap: () {
                        onSelectStage(stage);
                        Navigator.of(sheetCtx).pop();
                      },
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? tokens.softTint
                              : tokens.surfaceMuted,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: selected ? tokens.primary : tokens.border,
                            width: selected ? 1.6 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '${lang.tr('Step', 'ধাপ')} ${BnFormatters.number(index + 1, isBn: bn)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? tokens.primary
                                    : tokens.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              BnFormatters.taka(stage, isBn: bn),
                              style: AppTypography.amount(
                                context,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? tokens.deep
                                    : tokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bn = lang.isBn;
    final tokens = context.tokens;
    final previewStages = grade.stages.take(8).toList();
    final matchedIdx = grade.stages.indexWhere(
      (s) => s.round() == currentBasic.round(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                lang.tr('Quick Pay Scale Steps', 'দ্রুত বেতন ধাপ নির্বাচন'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
                ),
              ),
            ),
            if (matchedIdx >= 0)
              StatusBadge(
                label: lang.tr(
                  'Step ${matchedIdx + 1}',
                  'ধাপ ${BnFormatters.number(matchedIdx + 1)}',
                ),
                tone: AppStatusTone.primary,
                compact: true,
              ),
            const SizedBox(width: 6),
            TextButton(
              onPressed: () => _openAllStepsSheet(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                lang.tr(
                  'View All (${grade.stages.length})',
                  'সব দেখুন (${BnFormatters.number(grade.stages.length)})',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: previewStages.asMap().entries.map((entry) {
            final idx = entry.key;
            final stage = entry.value;
            final selected = currentBasic.round() == stage.round();
            return ChoiceChip(
              label: Text(
                '${BnFormatters.number(idx + 1, isBn: bn)}. ${BnFormatters.taka(stage, isBn: bn)}',
                style: AppTypography.tabular(
                  TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
              selected: selected,
              selectedColor: tokens.softTint,
              checkmarkColor: tokens.primary,
              side: BorderSide(
                color: selected ? tokens.primary : tokens.border,
              ),
              onSelected: (_) => onSelectStage(stage),
            );
          }).toList(),
        ),
      ],
    );
  }
}

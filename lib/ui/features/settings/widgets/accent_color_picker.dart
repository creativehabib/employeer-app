import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

class AccentColorPicker extends StatelessWidget {
  const AccentColorPicker({
    super.key,
    required this.selectedPreset,
    required this.lang,
    required this.onSelect,
  });

  final AppColorPreset selectedPreset;
  final LanguageController lang;
  final ValueChanged<AppColorPreset> onSelect;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final bn = lang.isBn;
    final secondaryText = isDark ? Colors.white60 : AppTheme.mutedSlate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.start,
          children: AppColorPreset.values.map((preset) {
            final selected = selectedPreset == preset;
            return Semantics(
              label: preset.label(bn),
              selected: selected,
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => onSelect(preset),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: AnimatedScale(
                      scale: selected ? 1.08 : 1.0,
                      duration: duration,
                      curve: Curves.easeOut,
                      child: AnimatedContainer(
                        duration: duration,
                        width: 42,
                        height: 42,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? preset.primary
                                : Colors.transparent,
                            width: 2.2,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: preset.primary,
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: preset.primary.withValues(
                                        alpha: 0.3,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: AnimatedSwitcher(
                            duration: duration,
                            child: selected
                                ? const Icon(
                                    Icons.check_rounded,
                                    key: ValueKey('check'),
                                    size: 18,
                                    color: Colors.white,
                                  )
                                : const SizedBox.shrink(key: ValueKey('empty')),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: duration,
          child: Align(
            key: ValueKey(selectedPreset),
            alignment: Alignment.centerLeft,
            child: Text(
              '${lang.tr('Selected color', 'নির্বাচিত রঙ')}: ${selectedPreset.label(bn)}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: secondaryText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

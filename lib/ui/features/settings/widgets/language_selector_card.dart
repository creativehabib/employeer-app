import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

class LanguageSelectorCard extends StatelessWidget {
  const LanguageSelectorCard({
    super.key,
    required this.selectedLang,
    required this.onSelect,
  });

  final AppLang selectedLang;
  final ValueChanged<AppLang> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final stackVertically = constraints.maxWidth < 310 || textScale > 1.35;

        final enCard = _LanguageOptionTile(
          code: 'EN',
          title: 'English (Default)',
          subtitle: 'Standard UI & numbers',
          selected: selectedLang == AppLang.en,
          onTap: () => onSelect(AppLang.en),
        );

        final bnCard = _LanguageOptionTile(
          code: 'বাং',
          title: 'বাংলা',
          subtitle: 'বাংলা ইন্টারফেস ও সংখ্যা',
          selected: selectedLang == AppLang.bn,
          onTap: () => onSelect(AppLang.bn),
        );

        if (stackVertically) {
          return Column(children: [enCard, const SizedBox(height: 10), bnCard]);
        }

        return Row(
          children: [
            Expanded(child: enCard),
            const SizedBox(width: 10),
            Expanded(child: bnCard),
          ],
        );
      },
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final primaryText = isDark ? Colors.white : AppTheme.inkDark;
    final secondaryText = isDark ? Colors.white60 : AppTheme.mutedSlate;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? cs.primary.withValues(alpha: isDark ? 0.16 : 0.08)
                  : (isDark
                        ? const Color(0xFF1A2422)
                        : const Color(0xFFF9FBFA)),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? cs.primary
                    : (isDark
                          ? const Color(0xFF2B3A37)
                          : AppTheme.borderSubtle),
                width: selected ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: selected
                        ? cs.primary
                        : cs.primary.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    code,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : cs.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: primaryText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 11.5, color: secondaryText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: duration,
                  child: selected
                      ? Icon(
                          Icons.check_circle_rounded,
                          key: const ValueKey('lang_selected'),
                          color: cs.primary,
                          size: 19,
                        )
                      : Icon(
                          Icons.radio_button_unchecked_rounded,
                          key: const ValueKey('lang_unselected'),
                          color: secondaryText.withValues(alpha: 0.45),
                          size: 19,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

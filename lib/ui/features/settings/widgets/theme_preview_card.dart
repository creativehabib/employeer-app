import 'package:flutter/material.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

class ThemeModeSelectorGrid extends StatelessWidget {
  const ThemeModeSelectorGrid({
    super.key,
    required this.selectedMode,
    required this.lang,
    required this.onSelect,
  });

  final ThemeMode selectedMode;
  final LanguageController lang;
  final ValueChanged<ThemeMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final options = [
      (mode: ThemeMode.light, label: lang.tr('Light', 'লাইট')),
      (mode: ThemeMode.dark, label: lang.tr('Dark', 'ডার্ক')),
      (mode: ThemeMode.system, label: lang.tr('System', 'সিস্টেম')),
    ];

    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          Expanded(
            child: ThemePreviewCard(
              mode: options[i].mode,
              label: options[i].label,
              selected: selectedMode == options[i].mode,
              onTap: () => onSelect(options[i].mode),
            ),
          ),
          if (i < options.length - 1) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class ThemePreviewCard extends StatelessWidget {
  const ThemePreviewCard({
    super.key,
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String label;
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

    final borderColor = selected
        ? cs.primary
        : (isDark ? const Color(0xFF2B3A37) : AppTheme.borderSubtle);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: selected
                  ? cs.primary.withValues(alpha: isDark ? 0.16 : 0.08)
                  : (isDark
                        ? const Color(0xFF1A2422)
                        : const Color(0xFFF9FBFA)),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: selected ? 2 : 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AspectRatio(
                  aspectRatio: 1.35,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _MiniDashboardPreview(
                      mode: mode,
                      accent: cs.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? cs.primary
                              : (isDark ? Colors.white70 : AppTheme.inkDark),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: duration,
                      child: selected
                          ? Padding(
                              key: const ValueKey('checked'),
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: cs.primary,
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('unchecked')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniDashboardPreview extends StatelessWidget {
  const _MiniDashboardPreview({required this.mode, required this.accent});

  final ThemeMode mode;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (mode == ThemeMode.system) {
      return Row(
        children: [
          Expanded(child: _MiniHalfCanvas(isDarkCanvas: false, accent: accent)),
          Expanded(child: _MiniHalfCanvas(isDarkCanvas: true, accent: accent)),
        ],
      );
    }
    return _MiniHalfCanvas(
      isDarkCanvas: mode == ThemeMode.dark,
      accent: accent,
    );
  }
}

class _MiniHalfCanvas extends StatelessWidget {
  const _MiniHalfCanvas({required this.isDarkCanvas, required this.accent});

  final bool isDarkCanvas;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final bg = isDarkCanvas ? const Color(0xFF0E1313) : const Color(0xFFF5F8F7);
    final card = isDarkCanvas ? const Color(0xFF1A2422) : Colors.white;
    final line = isDarkCanvas ? Colors.white24 : const Color(0xFFD6E2DF);

    return Container(
      color: bg,
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: line,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            flex: 3,
            child: Container(
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

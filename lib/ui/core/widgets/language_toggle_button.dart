import 'package:flutter/material.dart';
import '../app_strings.dart';
import '../app_theme.dart';

class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({
    super.key,
    required this.controller,
    this.onLightBackground = true,
  });

  final LanguageController controller;
  final bool onLightBackground;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isBn = controller.isBn;
        return InkWell(
          onTap: controller.toggle,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: onLightBackground
                  ? AppTheme.primarySoft
                  : Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: onLightBackground
                    ? AppTheme.primaryEmerald.withValues(alpha: 0.25)
                    : Colors.white.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.translate_rounded,
                  size: 15,
                  color: onLightBackground
                      ? AppTheme.primaryDeep
                      : Colors.white,
                ),
                const SizedBox(width: 5),
                Text(
                  isBn ? 'EN | বাংলা' : 'EN | বাং',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: onLightBackground
                        ? AppTheme.primaryDeep
                        : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

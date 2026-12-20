import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';

/// Refined frosted obsidian capsule dock with understated amber indicator.
class FloatingDock extends StatelessWidget {
  const FloatingDock({
    super.key,
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xCC14131D),
              borderRadius: BorderRadius.circular(32),
              border: const Border(
                top: BorderSide(color: ColorTokens.surfaceBorder, width: 0.6),
                left: BorderSide(color: ColorTokens.hairline, width: 0.5),
                right: BorderSide(color: ColorTokens.hairline, width: 0.5),
                bottom: BorderSide(color: ColorTokens.hairline, width: 0.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: ColorTokens.backgroundDeep.withValues(alpha: 0.65),
                  blurRadius: 32,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildItem(0, Icons.bedtime_outlined, 'Tonight'),
                const SizedBox(width: 6),
                _buildItem(1, Icons.auto_graph_outlined, 'Rhythm'),
                const SizedBox(width: 6),
                _buildItem(2, Icons.tune_outlined, 'Settings'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(int index, IconData icon, String label) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onSelect(index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 20 : 16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? ColorTokens.primaryAccent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: isSelected
                  ? ColorTokens.champagne
                  : ColorTokens.textTertiary,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyles.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                  color: ColorTokens.champagne,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

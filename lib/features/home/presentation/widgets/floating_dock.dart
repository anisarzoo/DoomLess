import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';

/// Refined frosted obsidian capsule dock with bespoke thin-stroke SVG icons.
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
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: ColorTokens.backgroundDeep.withValues(alpha: 0.65),
              blurRadius: 32,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xCC14131D),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: ColorTokens.surfaceBorder,
                  width: 0.7,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildItem(0, 'assets/svg/icons/icon_tonight.svg', 'Tonight'),
                  const SizedBox(width: 6),
                  _buildItem(1, 'assets/svg/icons/icon_rhythm.svg', 'Rhythm'),
                  const SizedBox(width: 6),
                  _buildItem(
                    2,
                    'assets/svg/icons/icon_settings.svg',
                    'Settings',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(int index, String iconAsset, String label) {
    final isSelected = currentIndex == index;
    final tint = isSelected ? ColorTokens.champagne : ColorTokens.textTertiary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        key: ValueKey('dock_tab_$index'),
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
              SvgPicture.asset(
                iconAsset,
                width: 19,
                height: 19,
                colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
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
      ),
    );
  }
}

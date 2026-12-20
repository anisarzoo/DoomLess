import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

/// Calm editorial bottom sheet guiding the user to enable Android's
/// Accessibility Service for system-wide dimming.
Future<void> showAccessibilityGuidanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: ColorTokens.surface,
    barrierColor: ColorTokens.backgroundDeep.withValues(alpha: 0.72),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 14, 28, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: ColorTokens.textPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  SvgPicture.asset(
                    'assets/svg/brand_mark.svg',
                    width: 32,
                    height: 32,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Enable Screen Dimming',
                      style: TextStyles.fraunces(
                        fontSize: 24,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'DoomLess uses Android’s Accessibility Service exclusively to apply a warm dimming overlay, gently cap media volume, and add subtle scroll friction. No screen content or typed text is ever read or stored.',
                style: TextStyles.dmSans(
                  fontSize: 14,
                  color: ColorTokens.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 20),
              TonalSurface(
                color: ColorTokens.surfaceSubtle,
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EyebrowLabel(
                      'Three quick steps',
                      padding: EdgeInsets.only(bottom: 10),
                    ),
                    _stepRow('1', 'Tap Open Accessibility Settings below'),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: HairlineDivider(),
                    ),
                    _stepRow('2', 'Find Downloaded apps or Installed services'),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: HairlineDivider(),
                    ),
                    _stepRow('3', 'Select DoomLess and switch it on'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    AccessibilityChannel.openAccessibilitySettings();
                  },
                  child: const Text('Open Accessibility Settings'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _stepRow(String number, String text) {
  return Row(
    children: [
      Text(
        number,
        style: TextStyles.fraunces(
          fontSize: 15,
          color: ColorTokens.primaryAccent,
          tabular: true,
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Text(
          text,
          style: TextStyles.dmSans(
            fontSize: 14,
            color: ColorTokens.textPrimary,
            height: 1.35,
          ),
        ),
      ),
    ],
  );
}

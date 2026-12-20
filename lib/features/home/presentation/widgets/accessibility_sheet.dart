import 'package:flutter/material.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

/// Shows a calm, transparent bottom sheet guiding the user to enable
/// Android's Accessibility Service for system-wide dimming.
Future<void> showAccessibilityGuidanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: ColorTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ColorTokens.surfaceBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.accessibility_new_outlined,
                      color: ColorTokens.primaryAccent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Enable Screen Dimming',
                      style: TextStyles.fraunces(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'DoomLess uses Android’s Accessibility Service exclusively to apply a warm dimming overlay, gently cap media volume, and add subtle scroll friction. No screen content or typed text is ever read or saved.',
                style: TextStyles.dmSans(
                  fontSize: 15,
                  color: ColorTokens.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ColorTokens.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ColorTokens.surfaceBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How to turn on:',
                      style: TextStyles.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: ColorTokens.primaryAccent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '1. Tap "Open Accessibility Settings" below\n2. Find "Downloaded apps" or "Installed services"\n3. Select "DoomLess" and switch it on',
                      style: TextStyles.dmSans(
                        fontSize: 14,
                        color: ColorTokens.textPrimary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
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

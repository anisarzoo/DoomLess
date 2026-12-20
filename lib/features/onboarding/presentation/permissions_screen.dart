import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/dusk_canvas.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

/// Final onboarding screen featuring bespoke layered-filter SVG artwork.
class PermissionsScreen extends ConsumerWidget {
  const PermissionsScreen({super.key});

  Future<void> _finishOnboarding(
    BuildContext context,
    WidgetRef ref, {
    required bool openSettings,
  }) async {
    await AccessibilityChannel.requestNotificationPermission();
    if (openSettings) {
      await AccessibilityChannel.openAccessibilitySettings();
    }
    await ref.read(preferencesRepositoryProvider).setOnboardingComplete();
    ref.read(preferencesRevisionProvider.notifier).bump();
    await AccessibilityChannel.syncSchedule();

    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => const DashboardScreen(),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: DuskCanvas(
        mood: DuskMood.evening,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          child: Row(
                            children: [
                              BackCircleButton(
                                onTap: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 16),
                                Text(
                                  'One last thing',
                                  style: TextStyles.fraunces(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: -0.7,
                                    color: ColorTokens.champagne,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'DoomLess uses Android’s Accessibility Service to gently dim your screen, lower loud media volume, and add subtle scroll friction across other apps.',
                                  style: TextStyles.dmSans(
                                    fontSize: 15,
                                    color: ColorTokens.textSecondary,
                                    height: 1.55,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const Spacer(),
                                const SizedBox(height: 20),
                                Center(
                                  child: SvgPicture.asset(
                                    'assets/svg/permissions_shield.svg',
                                    width: 248,
                                    height: 196,
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(height: 20),
                                TonalSurface(
                                  color: ColorTokens.surfaceSubtle,
                                  radius: 20,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 16,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.lock_outline_rounded,
                                        color: ColorTokens.success,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Your data stays on your device',
                                              style: TextStyles.dmSans(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: ColorTokens.textPrimary,
                                                height: 1.3,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'DoomLess never reads screen content, keystrokes, or personal data.',
                                              style: TextStyles.dmSans(
                                                fontSize: 12,
                                                color: ColorTokens.textTertiary,
                                                height: 1.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                                SizedBox(
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: () => _finishOnboarding(
                                      context,
                                      ref,
                                      openSettings: true,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.shield_outlined,
                                          size: 19,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Enable Permission',
                                          style: TextStyles.dmSans(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            height: 1.1,
                                            color: ColorTokens.background,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: () => _finishOnboarding(
                                    context,
                                    ref,
                                    openSettings: false,
                                  ),
                                  child: Text(
                                    'Maybe Later',
                                    style: TextStyles.dmSans(
                                      fontSize: 14,
                                      color: ColorTokens.textTertiary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

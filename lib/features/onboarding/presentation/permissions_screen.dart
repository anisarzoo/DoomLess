import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

/// Final onboarding step explaining Android Accessibility & Notification
/// permissions with full transparency.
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
      body: SafeArea(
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20.0,
                          vertical: 12.0,
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => Navigator.of(context).pop(),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: ColorTokens.textPrimary.withValues(
                                    alpha: 0.08,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.chevron_left_rounded,
                                  color: ColorTokens.textPrimary,
                                  size: 24,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 12),
                              Text(
                                'One last thing',
                                style: TextStyles.fraunces(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'DoomLess needs Accessibility permissions to gently dim your screen, cap loud audio, and add subtle scroll friction across other apps while you wind down.',
                                style: TextStyles.dmSans(
                                  fontSize: 16,
                                  color: ColorTokens.textSecondary.withValues(
                                    alpha: 0.9,
                                  ),
                                  height: 1.5,
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 24),
                              Center(
                                child: SizedBox(
                                  width: 180,
                                  height: 200,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Container(
                                        width: 140,
                                        height: 140,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: ColorTokens.primaryAccent
                                              .withValues(alpha: 0.08),
                                        ),
                                      ),
                                      Container(
                                        width: 110,
                                        height: 180,
                                        decoration: BoxDecoration(
                                          color: ColorTokens.surface,
                                          borderRadius: BorderRadius.circular(
                                            26,
                                          ),
                                          border: Border.all(
                                            color: ColorTokens.surfaceBorder,
                                            width: 1.5,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: ColorTokens.background
                                                  .withValues(alpha: 0.5),
                                              blurRadius: 20,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Positioned(
                                              top: 10,
                                              child: Container(
                                                width: 32,
                                                height: 5,
                                                decoration: BoxDecoration(
                                                  color: ColorTokens.textPrimary
                                                      .withValues(alpha: 0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                              ),
                                            ),
                                            Container(
                                              width: 56,
                                              height: 56,
                                              decoration: BoxDecoration(
                                                color: ColorTokens.primaryAccent
                                                    .withValues(alpha: 0.12),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons
                                                    .accessibility_new_outlined,
                                                color:
                                                    ColorTokens.primaryAccent,
                                                size: 32,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Positioned(
                                        right: 18,
                                        bottom: 12,
                                        child: Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: ColorTokens.primaryAccent,
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: ColorTokens.primaryAccent
                                                    .withValues(alpha: 0.4),
                                                blurRadius: 12,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            color: ColorTokens.background,
                                            size: 26,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 24),
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: ColorTokens.surface,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: ColorTokens.surfaceBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: ColorTokens.primaryAccent
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.lock_outline_rounded,
                                        color: ColorTokens.primaryAccent,
                                        size: 22,
                                      ),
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
                                              fontWeight: FontWeight.w700,
                                              height: 1.3,
                                              color: ColorTokens.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'DoomLess never reads screen content, keystrokes, or personal data.',
                                            style: TextStyles.dmSans(
                                              fontSize: 12,
                                              height: 1.4,
                                              color: ColorTokens.textSecondary
                                                  .withValues(alpha: 0.8),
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
                                height: 58,
                                child: ElevatedButton(
                                  onPressed: () => _finishOnboarding(
                                    context,
                                    ref,
                                    openSettings: true,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.shield_outlined,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Enable Permission',
                                        style: TextStyles.dmSans(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                          color: ColorTokens.background,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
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
                                    color: ColorTokens.textSecondary.withValues(
                                      alpha: 0.7,
                                    ),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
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
    );
  }
}

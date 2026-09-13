import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

class PermissionsScreen extends ConsumerWidget {
  const PermissionsScreen({super.key});

  Future<void> _finishOnboarding(BuildContext context, WidgetRef ref, {required bool openSettings}) async {
    if (openSettings) {
      AccessibilityChannel.openAccessibilitySettings();
    }
    await ref.read(preferencesRepositoryProvider).setOnboardingComplete();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const DashboardScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0F18),
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ColorTokens.textPrimary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: ColorTokens.textPrimary, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          'One last thing',
                          style: GoogleFonts.fraunces(
                            fontSize: 32,
                            fontWeight: FontWeight.w600,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('✨', style: TextStyle(fontSize: 26)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'DoomLess needs Accessibility permissions to gently dim your screen and slow down other apps while you wind down.',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        color: ColorTokens.textSecondary.withValues(alpha: 0.85),
                        height: 1.5,
                      ),
                    ),
                    const Spacer(),
                    // Smartphone Mock Illustration with Glowing Icon & Shield Badge
                    Center(
                      child: SizedBox(
                        width: 180,
                        height: 200,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Glowing orbital backdrop
                            Container(
                              width: 140,
                              height: 140,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ColorTokens.primaryAccent.withValues(alpha: 0.08),
                              ),
                            ),
                            // Mock phone body
                            Container(
                              width: 110,
                              height: 180,
                              decoration: BoxDecoration(
                                color: ColorTokens.surface,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: ColorTokens.surfaceBorder,
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: ColorTokens.background.withValues(alpha: 0.5),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Top notch
                                  Positioned(
                                    top: 10,
                                    child: Container(
                                      width: 32,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: ColorTokens.textPrimary.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                  // Accessibility golden figure
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: ColorTokens.primaryAccent.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.accessibility_new_rounded,
                                      color: ColorTokens.primaryAccent,
                                      size: 32,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Golden check shield badge bottom-right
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
                                      color: ColorTokens.primaryAccent.withValues(alpha: 0.4),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Color(0xFF0F0F14),
                                  size: 26,
                                  weight: 800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Privacy Guarantee Card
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
                              color: ColorTokens.primaryAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.lock_outline_rounded,
                              color: ColorTokens.primaryAccent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your data is always private',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: ColorTokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'DoomLess does not collect or share any personal data.',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    color: ColorTokens.textSecondary.withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Enable Permission Button
                    SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColorTokens.primaryAccent,
                          foregroundColor: const Color(0xFF0F0F14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: () => _finishOnboarding(context, ref, openSettings: true),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.shield_outlined, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Enable Permission',
                              style: GoogleFonts.dmSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward, size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Maybe Later Button
                    TextButton(
                      onPressed: () => _finishOnboarding(context, ref, openSettings: false),
                      child: Text(
                        'Maybe Later',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          color: ColorTokens.textSecondary.withValues(alpha: 0.6),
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
    );
  }
}

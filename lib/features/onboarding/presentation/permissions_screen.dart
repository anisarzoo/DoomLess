import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/dusk_canvas.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/home/presentation/dashboard_screen.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

/// Final onboarding step featuring a live animated Daylight-to-Sunset split
/// screen preview instead of a static clip-art illustration.
class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _sweepController.value = 0.55;
      _sweepController.stop();
    } else if (!_sweepController.isAnimating) {
      _sweepController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding({required bool openSettings}) async {
    await AccessibilityChannel.requestNotificationPermission();
    if (openSettings) {
      await AccessibilityChannel.openAccessibilitySettings();
    }
    await ref.read(preferencesRepositoryProvider).setOnboardingComplete();
    ref.read(preferencesRevisionProvider.notifier).bump();
    await AccessibilityChannel.syncSchedule();

    if (mounted) {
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
  Widget build(BuildContext context) {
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
                        // Matching top bar + 2 / 2 progress hairline
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 24, 0),
                          child: Row(
                            children: [
                              BackCircleButton(
                                onTap: () => Navigator.of(context).pop(),
                              ),
                              const Spacer(),
                              SizedBox(
                                width: 64,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(2),
                                  child: const LinearProgressIndicator(
                                    value: 1.0,
                                    minHeight: 3,
                                    backgroundColor:
                                        ColorTokens.surfaceElevated,
                                    color: ColorTokens.primaryAccent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '2 / 2',
                                style: TextStyles.dmSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  tabular: true,
                                  color: ColorTokens.textTertiary,
                                ),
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
                                const SizedBox(height: 36),
                                const EyebrowLabel(
                                  'Screen Overlay',
                                  padding: EdgeInsets.only(bottom: 10),
                                ),
                                Text(
                                  'One last thing',
                                  style: TextStyles.fraunces(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: -0.8,
                                    color: ColorTokens.champagne,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'DoomLess uses Android’s Accessibility Service to smoothly warm and dim other apps as bedtime approaches.',
                                  style: TextStyles.dmSans(
                                    fontSize: 15,
                                    color: ColorTokens.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(height: 24),
                                // Sleek animated Before -> After screen filter preview
                                AnimatedBuilder(
                                  animation: _sweepController,
                                  builder: (context, _) {
                                    final split =
                                        0.32 + (_sweepController.value * 0.36);
                                    return _FilterSplitPreview(split: split);
                                  },
                                ),
                                const SizedBox(height: 28),
                                // Crisp, honest 3-line privacy commitment
                                TonalSurface(
                                  color: ColorTokens.surfaceSubtle,
                                  radius: 22,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 16,
                                  ),
                                  child: Column(
                                    children: [
                                      _privacyLine(
                                        Icons.visibility_off_outlined,
                                        'DoomLess never reads screen content or text',
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        child: HairlineDivider(indent: 32),
                                      ),
                                      _privacyLine(
                                        Icons.keyboard_hide_outlined,
                                        'No keystrokes filtered or recorded',
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        child: HairlineDivider(indent: 32),
                                      ),
                                      _privacyLine(
                                        Icons.lock_outline_rounded,
                                        '100% on-device — zero accounts or ads',
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(height: 24),
                                SizedBox(
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        _finishOnboarding(openSettings: true),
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
                                  onPressed: () =>
                                      _finishOnboarding(openSettings: false),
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

  Widget _privacyLine(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 17, color: ColorTokens.success),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyles.dmSans(
              fontSize: 13,
              color: ColorTokens.textSecondary,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

/// Architectural split preview showing daylight vs. soft sunset amber overlay.
class _FilterSplitPreview extends StatelessWidget {
  const _FilterSplitPreview({required this.split});

  final double split;

  @override
  Widget build(BuildContext context) {
    return TonalSurface(
      radius: 26,
      color: ColorTokens.surface,
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 176,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final dividerX = w * split;
            return Stack(
              fit: StackFit.expand,
              children: [
                // Base cool-neutral minimalist app feed preview
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF4F6680),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 112,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: ColorTokens.textPrimary.withValues(
                                      alpha: 0.72,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: 68,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: ColorTokens.textPrimary.withValues(
                                      alpha: 0.3,
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF3E5A78),
                                Color(0xFF56657A),
                                Color(0xFF2D394A),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 150,
                        height: 6,
                        decoration: BoxDecoration(
                          color: ColorTokens.textPrimary.withValues(
                            alpha: 0.48,
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
                // Right side: real warm amber sunset dimming overlay!
                Positioned(
                  left: dividerX,
                  top: 0,
                  right: 0,
                  bottom: 0,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: const Color(0xFFFF8C00).withValues(alpha: 0.34),
                      ),
                      ColoredBox(
                        color: ColorTokens.backgroundDeep.withValues(
                          alpha: 0.52,
                        ),
                      ),
                    ],
                  ),
                ),
                // Delicate luminous split line
                Positioned(
                  left: dividerX - 1,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 1.5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          ColorTokens.champagne.withValues(alpha: 0.0),
                          ColorTokens.champagne.withValues(alpha: 0.85),
                          ColorTokens.primaryAccent.withValues(alpha: 0.85),
                          ColorTokens.primaryAccent.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Subtle floating captions
                Positioned(
                  left: 16,
                  bottom: 12,
                  child: Text(
                    'DAYLIGHT',
                    style: TextStyles.dmSans(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                      color: ColorTokens.textPrimary.withValues(alpha: 0.72),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 12,
                  child: Text(
                    'SUNSET',
                    style: TextStyles.dmSans(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                      color: ColorTokens.champagne.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

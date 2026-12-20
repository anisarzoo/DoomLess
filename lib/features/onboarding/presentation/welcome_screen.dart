import 'package:flutter/material.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'bedtime_picker_screen.dart';

/// Onboarding welcome screen introducing DoomLess's core wind-down pillars.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
        );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildPillarCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: ColorTokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ColorTokens.surfaceBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: ColorTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyles.dmSans(
                    fontSize: 13,
                    color: ColorTokens.textSecondary.withValues(alpha: 0.85),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorTokens.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/welcome_bg.webp',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 16.0,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: IntrinsicHeight(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Opacity(
                            opacity: _fadeAnimation.value,
                            child: SlideTransition(
                              position: _slideAnimation,
                              child: child,
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ColorTokens.surface,
                                border: Border.all(
                                  color: ColorTokens.primaryAccent.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                              ),
                              child: const Icon(
                                Icons.wb_twilight_outlined,
                                size: 38,
                                color: ColorTokens.primaryAccent,
                              ),
                            ),
                            const SizedBox(height: 20),
                            RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: TextStyles.fraunces(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w600,
                                  height: 1.2,
                                ),
                                children: [
                                  const TextSpan(text: 'Welcome to '),
                                  TextSpan(
                                    text: 'DoomLess',
                                    style: TextStyles.fraunces(
                                      fontSize: 32,
                                      color: ColorTokens.primaryAccent,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Your digital wind-down companion.\nNo hard lockouts — just organic calm.',
                              style: TextStyles.dmSans(
                                fontSize: 15,
                                color: ColorTokens.textSecondary.withValues(
                                  alpha: 0.9,
                                ),
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 28),
                            _buildPillarCard(
                              icon: Icons.brightness_4_outlined,
                              title: 'Gradual Sunset Light',
                              subtitle:
                                  'Warms & softens screen brightness naturally over ${SunsetMath.defaultDurationMinutes} minutes before bedtime.',
                              color: ColorTokens.primaryAccent,
                            ),
                            _buildPillarCard(
                              icon: Icons.touch_app_outlined,
                              title: 'Calm Scroll Friction',
                              subtitle:
                                  'Adds gentle tactile cues and softer volume ceilings so late-night feeds feel less engaging.',
                              color: ColorTokens.secondaryAccent,
                            ),
                            _buildPillarCard(
                              icon: Icons.lock_open_outlined,
                              title: 'No Guilt, No Lockouts',
                              subtitle:
                                  'You are always in complete control. Pause or adjust at any time.',
                              color: ColorTokens.success,
                            ),
                            const Spacer(),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 20,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: ColorTokens.primaryAccent,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: ColorTokens.textPrimary.withValues(
                                      alpha: 0.25,
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: ColorTokens.textPrimary.withValues(
                                      alpha: 0.25,
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    PageRouteBuilder(
                                      pageBuilder: (_, _, _) =>
                                          const BedtimePickerScreen(),
                                      transitionsBuilder:
                                          (_, animation, _, child) =>
                                              FadeTransition(
                                                opacity: animation,
                                                child: child,
                                              ),
                                    ),
                                  );
                                },
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Get Started',
                                      style: TextStyles.dmSans(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        height: 1.2,
                                        color: ColorTokens.background,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

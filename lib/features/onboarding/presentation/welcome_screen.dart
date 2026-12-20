import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/core/constants/sunset_math.dart';
import 'bedtime_picker_screen.dart';

/// Editorial onboarding welcome screen framed over full-bleed SVG dusk art.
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
        Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
        );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildPillarRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: accent, size: 19),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyles.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: ColorTokens.champagne,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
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
        fit: StackFit.expand,
        children: [
          SvgPicture.asset('assets/svg/welcome_horizon.svg', fit: BoxFit.cover),
          // Soft top-to-mid veil ensuring effortless serif legibility
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x990C0C12),
                  Color(0x400C0C12),
                  Color(0x100C0C12),
                  Color(0xCC0B0B10),
                ],
                stops: [0.0, 0.35, 0.62, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28.0,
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
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 16),
                            Center(
                              child: SvgPicture.asset(
                                'assets/svg/brand_mark.svg',
                                width: 52,
                                height: 52,
                              ),
                            ),
                            const SizedBox(height: 20),
                            RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: TextStyles.fraunces(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w300,
                                  letterSpacing: -0.8,
                                  height: 1.15,
                                ),
                                children: [
                                  const TextSpan(text: 'Welcome to '),
                                  TextSpan(
                                    text: 'DoomLess',
                                    style: TextStyles.fraunces(
                                      fontSize: 36,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: -0.8,
                                      color: ColorTokens.champagne,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Your evening wind-down companion.\nNo hard lockouts — just organic calm.',
                              style: TextStyles.dmSans(
                                fontSize: 15,
                                color: ColorTokens.textSecondary.withValues(
                                  alpha: 0.9,
                                ),
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 32),
                            // Open hairline-divided list (no heavy stacked boxes)
                            _buildPillarRow(
                              icon: Icons.brightness_4_outlined,
                              title: 'Gradual Sunset Light',
                              subtitle:
                                  'Warms & softens screen brightness naturally over ${SunsetMath.defaultDurationMinutes} minutes before bedtime.',
                              accent: ColorTokens.primaryAccent,
                            ),
                            const HairlineDivider(indent: 35),
                            _buildPillarRow(
                              icon: Icons.touch_app_outlined,
                              title: 'Calm Scroll Friction',
                              subtitle:
                                  'Gentle tactile cues and quieter volume ceilings make late-night scrolling less gripping.',
                              accent: ColorTokens.secondaryAccent,
                            ),
                            const HairlineDivider(indent: 35),
                            _buildPillarRow(
                              icon: Icons.lock_open_outlined,
                              title: 'No Guilt, No Lockouts',
                              subtitle:
                                  'Pause tonight or customize any sensory layer whenever you choose.',
                              accent: ColorTokens.success,
                            ),
                            const Spacer(),
                            const SizedBox(height: 28),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 20,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: ColorTokens.primaryAccent,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: ColorTokens.textPrimary.withValues(
                                      alpha: 0.25,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: ColorTokens.textPrimary.withValues(
                                      alpha: 0.25,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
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
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        height: 1.1,
                                        color: ColorTokens.background,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 19,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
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

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';

class StatsView extends StatelessWidget {
  const StatsView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Weekly Rhythm',
            style: GoogleFonts.fraunces(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Every night is unique. Here is your recent wind-down pattern.',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: ColorTokens.textSecondary.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 24),

          // 7-Day Sparkline Bar Chart Card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF151828),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Sunset Completion',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'This Week',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ColorTokens.primaryAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Bars
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildDayBar('Mon', 0.85, true),
                    _buildDayBar('Tue', 0.90, true),
                    _buildDayBar('Wed', 0.65, true),
                    _buildDayBar('Thu', 0.95, true),
                    _buildDayBar('Fri', 0.40, false),
                    _buildDayBar('Sat', 0.80, true),
                    _buildDayBar('Sun', 1.0, true, isToday: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2x2 Grid of Scientific Wind-Down Stats
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.timer_outlined,
                  title: 'Wind-Down Avg',
                  value: '42 mins',
                  subtitle: 'Optimal for melatonin onset',
                  accentColor: ColorTokens.primaryAccent,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.nightlight_round,
                  title: 'Weekly Rhythm',
                  value: '5 nights',
                  subtitle: 'Consistent wind-down routine',
                  accentColor: const Color(0xFFE8836B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.brightness_medium_outlined,
                  title: 'Screen Dimming',
                  value: '18% floor',
                  subtitle: 'Visual warmth shift applied',
                  accentColor: const Color(0xFF7EC8A0),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.touch_app_outlined,
                  title: 'Scroll Viscosity',
                  value: '2.5x heavy',
                  subtitle: 'Tactile scroll resistance',
                  accentColor: const Color(0xFFC8C8D4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Empowering Status Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF151828),
                  ColorTokens.primaryAccent.withValues(alpha: 0.12),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: ColorTokens.primaryAccent.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: ColorTokens.primaryAccent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.auto_awesome,
                    color: ColorTokens.primaryAccent,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sunset Engine Optimized',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ColorTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your phone smoothly reduces dopamine stimulation leading up to bedtime without forced lockouts.',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: ColorTokens.textSecondary.withValues(alpha: 0.85),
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
        ],
      ),
    );
  }

  Widget _buildDayBar(String day, double fraction, bool isCompleted, {bool isToday = false}) {
    final height = (fraction * 100).clamp(18.0, 100.0);
    return Column(
      children: [
        Container(
          width: 28,
          height: 105,
          alignment: Alignment.bottomCenter,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOutCubic,
            width: 26,
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isToday
                    ? [
                        ColorTokens.primaryAccent,
                        ColorTokens.primaryAccent.withValues(alpha: 0.7),
                      ]
                    : isCompleted
                        ? [
                            ColorTokens.primaryAccent.withValues(alpha: 0.75),
                            ColorTokens.primaryAccent.withValues(alpha: 0.35),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.15),
                            Colors.white.withValues(alpha: 0.05),
                          ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(8),
              border: isToday
                  ? Border.all(color: ColorTokens.primaryAccent, width: 1.5)
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          day,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday ? ColorTokens.primaryAccent : ColorTokens.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF151828),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: GoogleFonts.fraunces(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color: ColorTokens.textSecondary.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

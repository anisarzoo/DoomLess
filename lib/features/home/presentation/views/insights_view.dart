import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';

class InsightsView extends StatelessWidget {
  const InsightsView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sunset Science',
            style: GoogleFonts.fraunces(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'How DoomLess gradually makes your screen unstimulating without hard lockouts.',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: ColorTokens.textSecondary.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 24),

          // About DoomLess Card inside Insights
          GestureDetector(
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'DoomLess',
                applicationVersion: '1.0.0 MVP',
                applicationLegalese: '© 2026 The DoomLess Team',
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    'DoomLess is a digital sleep-readiness app that gradually and scientifically makes the phone boring and unstimulating before bedtime — without hard lockouts or shame-based time restrictions.',
                  ),
                ],
              );
            },
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF151828),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: ColorTokens.primaryAccent.withValues(alpha: 0.25),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ColorTokens.primaryAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.info_outline, color: ColorTokens.primaryAccent, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'About DoomLess',
                          style: GoogleFonts.fraunces(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: ColorTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'The science of gentle disengagement — tap to inspect version & mission.',
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: ColorTokens.textSecondary.withValues(alpha: 0.85),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white54),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          _buildInsightCard(
            icon: Icons.auto_graph_rounded,
            title: 'The Sigmoid Twilight Curve',
            tag: 'CIRCADIAN SCIENCE',
            accentColor: ColorTokens.primaryAccent,
            description:
                'Instead of jarring sudden cutoffs, DoomLess applies a mathematical sigmoid curve that smoothly transitions screen warmth down to 1800K and brightness down to 18%. This natural twilight progression cues your brain’s pineal gland to release melatonin organically.',
          ),
          const SizedBox(height: 16),

          _buildInsightCard(
            icon: Icons.touch_app_rounded,
            title: 'Tactile Viscosity & Heavy Scroll',
            tag: 'INTERACTION DESIGN',
            accentColor: const Color(0xFFE8836B),
            description:
                'Endless feeds exploit dopamine through hyper-reactive scrolling. By introducing microscopic 25ms scroll viscosity and scaling developer animations to 2.5x, DoomLess makes rapid scrolling feel heavy and unrewarding—without ever swallowing your taps.',
          ),
          const SizedBox(height: 16),

          _buildInsightCard(
            icon: Icons.volume_down_rounded,
            title: 'Acoustic Softening',
            tag: 'AUDITORY LAYER',
            accentColor: const Color(0xFF7EC8A0),
            description:
                'Sudden loud audio spikes alert the nervous system and delay sleep onset. During the sunset window, audio transitions smoothly toward a softer volume ceiling so your evening remains calm.',
          ),
          const SizedBox(height: 16),

          _buildInsightCard(
            icon: Icons.favorite_outline_rounded,
            title: 'Autonomy Over Guilt',
            tag: 'ETHICAL PHILOSOPHY',
            accentColor: const Color(0xFFC8C8D4),
            description:
                'Hard lockouts create frustration and rebellion. DoomLess never forces your phone off or shames you with broken streak counters. You are always in control of your rest.',
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildInsightCard({
    required IconData icon,
    required String title,
    required String tag,
    required String description,
    required Color accentColor,
  }) {
    return Container(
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
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  tag,
                  style: GoogleFonts.dmSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: GoogleFonts.fraunces(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: ColorTokens.textSecondary.withValues(alpha: 0.85),
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

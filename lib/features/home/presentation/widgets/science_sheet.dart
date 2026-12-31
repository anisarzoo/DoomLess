import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';

/// Live telemetry sheet revealing real-time active parameters emitted by the
/// Sunset Engine (`sunsetInterventionBundleProvider`).
Future<void> showLiveScienceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: ColorTokens.surface,
    barrierColor: ColorTokens.backgroundDeep.withValues(alpha: 0.72),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (_) => const _LiveScienceSheetBody(),
  );
}

class _LiveScienceSheetBody extends ConsumerWidget {
  const _LiveScienceSheetBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bundle = ref.watch(sunsetInterventionBundleProvider);
    final prefs = ref.watch(preferencesRepositoryProvider);
    final pct = (bundle.progress * 100).round();
    final warmthK = bundle.visual.warmthKelvin.round();
    final brightnessPct = (bundle.visual.brightness * 100).round();
    final volumePct = (bundle.audio.volumeCeiling * 100).round();
    final scrollSpeed = bundle.interaction.scrollSpeedFactor.toStringAsFixed(2);
    final animScale = bundle.interaction.animationDurationFactor
        .toStringAsFixed(2);
    final heartbeatState = !bundle.haptic.isEnabled
        ? 'Off'
        : bundle.haptic.isActive
        ? 'Active (12s pulse)'
        : 'Starts at 67%';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 14, 28, 28),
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
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const EyebrowLabel(
                        'Live Sunset Telemetry',
                        padding: EdgeInsets.only(bottom: 4),
                      ),
                      Text(
                        prefs.curvePreset.label,
                        style: TextStyles.fraunces(
                          fontSize: 24,
                          fontWeight: FontWeight.w400,
                          color: ColorTokens.champagne,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$pct%',
                  style: TextStyles.fraunces(
                    fontSize: 32,
                    fontWeight: FontWeight.w300,
                    tabular: true,
                    color: ColorTokens.primaryAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TonalSurface(
              color: ColorTokens.surfaceSubtle,
              radius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Column(
                children: [
                  _row(
                    'Color temperature',
                    '${warmthK}K',
                    bundle.visual.isEnabled,
                  ),
                  const HairlineDivider(),
                  _row(
                    'Warmth tone',
                    prefs.warmthTone.label,
                    bundle.visual.isEnabled,
                  ),
                  const HairlineDivider(),
                  _row(
                    'Max dim floor',
                    '${(prefs.maxDimPercent * 100).round()}%',
                    bundle.visual.isEnabled,
                  ),
                  const HairlineDivider(),
                  _row(
                    'Target brightness',
                    '$brightnessPct%',
                    bundle.visual.isEnabled,
                  ),
                  const HairlineDivider(),
                  _row(
                    'Media volume cap',
                    '$volumePct%',
                    bundle.audio.isEnabled,
                  ),
                  const HairlineDivider(),
                  _row(
                    'Scroll pacing',
                    '${scrollSpeed}x',
                    bundle.interaction.isEnabled,
                  ),
                  const HairlineDivider(),
                  _row(
                    'UI animation pace',
                    '${animScale}x',
                    bundle.interaction.isEnabled,
                  ),
                  const HairlineDivider(),
                  _row(
                    'Resting haptics',
                    heartbeatState,
                    bundle.haptic.isEnabled,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'DoomLess follows a normalized ${prefs.sunsetDurationMinutes}-minute ${prefs.curvePreset.label.toLowerCase()} sigmoid curve instead of abrupt lockouts — easing light, motion, and sound together to support natural melatonin onset.',
              style: TextStyles.dmSans(
                fontSize: 12,
                color: ColorTokens.textTertiary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, bool enabled) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyles.dmSans(
              fontSize: 13,
              color: enabled
                  ? ColorTokens.textSecondary
                  : ColorTokens.textTertiary,
            ),
          ),
          Text(
            enabled ? value : 'Paused',
            style: TextStyles.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              tabular: true,
              color: enabled ? ColorTokens.champagne : ColorTokens.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

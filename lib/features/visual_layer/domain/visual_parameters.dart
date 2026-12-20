import 'package:doomless/core/constants/sunset_math.dart';

/// Computed visual parameters emitted by the Sunset Engine.
///
/// Implements the visual parameter decay specified in AGENTS.md:
/// - Saturation: 100% → 0% (sigmoid decay)
/// - Warmth: 6500K → 1800K (linear decay)
/// - Brightness: 100% → 15% (sigmoid decay)
/// - Contrast: 100% → 70% (linear decay)
class VisualParameters {
  const VisualParameters({
    required this.saturation,
    required this.warmthKelvin,
    required this.brightness,
    required this.contrast,
    required this.isEnabled,
  });

  /// 1.0 (full color) to 0.0 (monochrome)
  final double saturation;

  /// 6500K (daylight) to 1800K (candlelight/dusk)
  final double warmthKelvin;

  /// 1.0 (unaltered) to 0.15 (deep dimming)
  final double brightness;

  /// 1.0 (100% contrast) to 0.70 (softened contrast)
  final double contrast;

  final bool isEnabled;

  /// Default baseline (no intervention)
  static const baseline = VisualParameters(
    saturation: 1.0,
    warmthKelvin: 6500.0,
    brightness: 1.0,
    contrast: 1.0,
    isEnabled: true,
  );

  /// Computes active parameters from sunset progress [0.0 to 1.0].
  factory VisualParameters.fromProgress(
    double progress, {
    bool isEnabled = true,
  }) {
    if (!isEnabled) {
      return const VisualParameters(
        saturation: 1.0,
        warmthKelvin: 6500.0,
        brightness: 1.0,
        contrast: 1.0,
        isEnabled: false,
      );
    }
    if (progress <= 0.0) return baseline;

    return VisualParameters(
      saturation: SunsetMath.visualSaturation(progress),
      warmthKelvin: SunsetMath.visualWarmthKelvin(progress),
      brightness: SunsetMath.visualBrightness(progress),
      contrast: SunsetMath.visualContrast(progress),
      isEnabled: isEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VisualParameters &&
          runtimeType == other.runtimeType &&
          (saturation - other.saturation).abs() < 0.001 &&
          (warmthKelvin - other.warmthKelvin).abs() < 1.0 &&
          (brightness - other.brightness).abs() < 0.001 &&
          (contrast - other.contrast).abs() < 0.001 &&
          isEnabled == other.isEnabled;

  @override
  int get hashCode => Object.hash(
    (saturation * 100).round(),
    warmthKelvin.round(),
    (brightness * 100).round(),
    (contrast * 100).round(),
    isEnabled,
  );
}

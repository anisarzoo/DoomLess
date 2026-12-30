import 'package:doomless/core/database/doomless_database.dart';

/// Gentle on-device observation derived purely from local `SleepLogs`.
class SleepInsight {
  const SleepInsight({
    required this.factor,
    required this.averageWithFactor,
    required this.averageWithoutFactor,
    required this.sampleCount,
  });

  final String factor;
  final double averageWithFactor;
  final double averageWithoutFactor;
  final int sampleCount;

  /// Supportive, curiosity-driven message adhering to DoomLess tone guidelines.
  String get summary {
    final withStr = averageWithFactor.toStringAsFixed(1);
    if (averageWithFactor < averageWithoutFactor - 0.3) {
      return 'On $sampleCount nights tagged “$factor”, rest averaged $withStr moons — worth noticing gently.';
    }
    return 'On $sampleCount nights tagged “$factor”, you averaged $withStr moons of rest.';
  }
}

/// Aggregated summary of how often a wind-down tag appears and its restfulness.
class FactorBreakdown {
  const FactorBreakdown({
    required this.factor,
    required this.count,
    required this.averageRating,
  });

  final String factor;
  final int count;
  final double? averageRating;
}

/// Computes calm local correlations between wind-down tags and restfulness.
///
/// Requires at least 3 rated logs and at least 2 logs with a given factor.
/// Prefers helpful positive patterns first; if none show a lift, gently
/// surfaces the clearest disrupting factor when delta <= -0.5.
SleepInsight? computeTopSleepInsight(List<SleepLog> logs) {
  final rated = logs.where((l) => (l.rating ?? 0) > 0).toList();
  if (rated.length < 3) return null;

  final ratingsByFactor = <String, List<int>>{};
  for (final log in rated) {
    final rating = log.rating!;
    final tags =
        log.factors
            ?.split(',')
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toSet() ??
        const <String>{};
    for (final tag in tags) {
      ratingsByFactor.putIfAbsent(tag, () => []).add(rating);
    }
  }

  SleepInsight? bestPositive;
  double bestPositiveDelta = 0.0;
  SleepInsight? clearestDip;
  double clearestDipDelta = -0.5;

  for (final entry in ratingsByFactor.entries) {
    final withScores = entry.value;
    if (withScores.length < 2) continue;

    final withoutScores = <int>[];
    for (final log in rated) {
      final tags =
          log.factors
              ?.split(',')
              .map((t) => t.trim())
              .where((t) => t.isNotEmpty)
              .toSet() ??
          const <String>{};
      if (!tags.contains(entry.key)) {
        withoutScores.add(log.rating!);
      }
    }

    final avgWith = withScores.reduce((a, b) => a + b) / withScores.length;
    final avgWithout = withoutScores.isEmpty
        ? avgWith
        : withoutScores.reduce((a, b) => a + b) / withoutScores.length;
    final delta = avgWith - avgWithout;

    if (delta > bestPositiveDelta) {
      bestPositiveDelta = delta;
      bestPositive = SleepInsight(
        factor: entry.key,
        averageWithFactor: avgWith,
        averageWithoutFactor: avgWithout,
        sampleCount: withScores.length,
      );
    } else if (delta <= clearestDipDelta) {
      clearestDipDelta = delta;
      clearestDip = SleepInsight(
        factor: entry.key,
        averageWithFactor: avgWith,
        averageWithoutFactor: avgWithout,
        sampleCount: withScores.length,
      );
    }
  }

  return bestPositive ?? clearestDip;
}

/// Returns per-tag usage counts and average ratings sorted by restfulness.
List<FactorBreakdown> computeFactorBreakdowns(List<SleepLog> logs) {
  final counts = <String, int>{};
  final ratings = <String, List<int>>{};

  for (final log in logs) {
    final tags =
        log.factors
            ?.split(',')
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toSet() ??
        const <String>{};
    for (final tag in tags) {
      counts[tag] = (counts[tag] ?? 0) + 1;
      if ((log.rating ?? 0) > 0) {
        ratings.putIfAbsent(tag, () => []).add(log.rating!);
      }
    }
  }

  final items = counts.entries.map((e) {
    final scores = ratings[e.key];
    final avg = (scores == null || scores.isEmpty)
        ? null
        : scores.reduce((a, b) => a + b) / scores.length;
    return FactorBreakdown(factor: e.key, count: e.value, averageRating: avg);
  }).toList();

  items.sort((a, b) {
    final rA = a.averageRating ?? -1;
    final rB = b.averageRating ?? -1;
    if (rA != rB) return rB.compareTo(rA);
    return b.count.compareTo(a.count);
  });
  return items;
}

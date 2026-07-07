import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'preferences_repository.g.dart';

class PreferencesRepository {
  PreferencesRepository(this._prefs);
  final SharedPreferences _prefs;

  static const _onboardingCompleteKey = 'onboardingComplete';
  static const _bedtimeHourKey = 'bedtimeHour';
  static const _bedtimeMinuteKey = 'bedtimeMinute';
  static const _lastReflectionDateKey = 'lastReflectionDate';

  bool get isOnboardingComplete => _prefs.getBool(_onboardingCompleteKey) ?? false;

  Future<void> setOnboardingComplete() async {
    await _prefs.setBool(_onboardingCompleteKey, true);
  }

  DateTime? getLastReflectionDate() {
    final ms = _prefs.getInt(_lastReflectionDateKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setLastReflectionDate(DateTime date) async {
    await _prefs.setInt(_lastReflectionDateKey, date.millisecondsSinceEpoch);
  }

  // Returns today's instance of the bedtime, or null if not set
  DateTime? getBedtime() {
    final hour = _prefs.getInt(_bedtimeHourKey);
    final minute = _prefs.getInt(_bedtimeMinuteKey);
    if (hour == null || minute == null) return null;
    
    final now = DateTime.now();
    var bedtime = DateTime(now.year, now.month, now.day, hour, minute);
    
    // If bedtime has already passed today, it might mean it's for tomorrow, 
    // but the engine will handle relative delta calculations.
    return bedtime;
  }

  Future<void> setBedtime(int hour, int minute) async {
    await _prefs.setInt(_bedtimeHourKey, hour);
    await _prefs.setInt(_bedtimeMinuteKey, minute);
  }

  Future<void> clearBedtime() async {
    await _prefs.remove(_bedtimeHourKey);
    await _prefs.remove(_bedtimeMinuteKey);
  }
}

@Riverpod(keepAlive: true)
SharedPreferences sharedPreferences(Ref ref) {
  throw UnimplementedError('Initialize this in main.dart');
}

@Riverpod(keepAlive: true)
PreferencesRepository preferencesRepository(Ref ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return PreferencesRepository(prefs);
}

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
  
  static const _isManualSunsetActiveKey = 'isManualSunsetActive';
  static const _manualSunsetStartTimeKey = 'manualSunsetStartTime';
  static const _sunsetDurationMinutesKey = 'sunsetDurationMinutes';
  
  static const _moduleVisualKey = 'moduleVisual';
  static const _moduleInteractionKey = 'moduleInteraction';
  static const _moduleAudioKey = 'moduleAudio';
  static const _moduleHapticKey = 'moduleHaptic';
  static const _moduleCognitiveKey = 'moduleCognitive';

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

  bool get isManualSunsetActive => _prefs.getBool(_isManualSunsetActiveKey) ?? false;

  DateTime? getManualSunsetStartTime() {
    final ms = _prefs.getInt(_manualSunsetStartTimeKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  int get sunsetDurationMinutes => _prefs.getInt(_sunsetDurationMinutesKey) ?? 90;

  Future<void> setSunsetDurationMinutes(int minutes) async {
    await _prefs.setInt(_sunsetDurationMinutesKey, minutes);
  }

  Future<void> startManualSunset() async {
    await _prefs.setBool(_isManualSunsetActiveKey, true);
    await _prefs.setInt(_manualSunsetStartTimeKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> stopManualSunset() async {
    await _prefs.setBool(_isManualSunsetActiveKey, false);
    await _prefs.remove(_manualSunsetStartTimeKey);
  }

  bool isModuleEnabled(String moduleKey) {
    return _prefs.getBool(moduleKey) ?? true;
  }

  Future<void> setModuleEnabled(String moduleKey, bool enabled) async {
    await _prefs.setBool(moduleKey, enabled);
  }

  bool get isVisualModuleEnabled => isModuleEnabled(_moduleVisualKey);
  bool get isInteractionModuleEnabled => isModuleEnabled(_moduleInteractionKey);
  bool get isAudioModuleEnabled => isModuleEnabled(_moduleAudioKey);
  bool get isHapticModuleEnabled => isModuleEnabled(_moduleHapticKey);
  bool get isCognitiveModuleEnabled => isModuleEnabled(_moduleCognitiveKey);

  Future<void> setVisualModuleEnabled(bool enabled) => setModuleEnabled(_moduleVisualKey, enabled);
  Future<void> setInteractionModuleEnabled(bool enabled) => setModuleEnabled(_moduleInteractionKey, enabled);
  Future<void> setAudioModuleEnabled(bool enabled) => setModuleEnabled(_moduleAudioKey, enabled);
  Future<void> setHapticModuleEnabled(bool enabled) => setModuleEnabled(_moduleHapticKey, enabled);
  Future<void> setCognitiveModuleEnabled(bool enabled) => setModuleEnabled(_moduleCognitiveKey, enabled);

  // Auto-sunset: repeats every night automatically
  static const _isAutoSunsetEnabledKey = 'isAutoSunsetEnabled';
  bool get isAutoSunsetEnabled => _prefs.getBool(_isAutoSunsetEnabledKey) ?? true;
  Future<void> setAutoSunsetEnabled(bool enabled) async {
    await _prefs.setBool(_isAutoSunsetEnabledKey, enabled);
  }

  // Sunset reminder notification
  static const _isSunsetReminderEnabledKey = 'isSunsetReminderEnabled';
  bool get isSunsetReminderEnabled => _prefs.getBool(_isSunsetReminderEnabledKey) ?? true;
  Future<void> setSunsetReminderEnabled(bool enabled) async {
    await _prefs.setBool(_isSunsetReminderEnabledKey, enabled);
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

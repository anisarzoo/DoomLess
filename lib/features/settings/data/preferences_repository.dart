import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doomless/core/constants/sunset_math.dart';

part 'preferences_repository.g.dart';

/// Repository wrapping `SharedPreferences` for all on-device user settings.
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
  static const _skippedUntilMsKey = 'skippedUntilMs';
  static const _activeSessionStartMsKey = 'activeSessionStartMs';
  static const _lastLoggedWindowKey = 'lastLoggedWindowKey';

  static const _moduleVisualKey = 'moduleVisual';
  static const _moduleInteractionKey = 'moduleInteraction';
  static const _moduleAudioKey = 'moduleAudio';
  static const _moduleHapticKey = 'moduleHaptic';
  static const _moduleCognitiveKey = 'moduleCognitive';

  static const _isAutoSunsetEnabledKey = 'isAutoSunsetEnabled';
  static const _isSunsetReminderEnabledKey = 'isSunsetReminderEnabled';

  /// Reloads values from persistent disk storage (important after native writes).
  Future<void> reload() => _prefs.reload();

  bool get isOnboardingComplete =>
      _prefs.getBool(_onboardingCompleteKey) ?? false;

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

  /// Returns today's DateTime instance of the configured bedtime, or null.
  DateTime? getBedtime() {
    final hour = _prefs.getInt(_bedtimeHourKey);
    final minute = _prefs.getInt(_bedtimeMinuteKey);
    if (hour == null || minute == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  Future<void> setBedtime(int hour, int minute) async {
    await _prefs.setInt(_bedtimeHourKey, hour);
    await _prefs.setInt(_bedtimeMinuteKey, minute);
    await clearSkip();
  }

  Future<void> clearBedtime() async {
    await _prefs.remove(_bedtimeHourKey);
    await _prefs.remove(_bedtimeMinuteKey);
  }

  bool get isManualSunsetActive =>
      _prefs.getBool(_isManualSunsetActiveKey) ?? false;

  DateTime? getManualSunsetStartTime() {
    final ms = _prefs.getInt(_manualSunsetStartTimeKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Configured wind-down window length clamped to `[15, 120]` minutes (default `45`).
  int get sunsetDurationMinutes {
    final raw =
        _prefs.getInt(_sunsetDurationMinutesKey) ??
        SunsetMath.defaultDurationMinutes;
    return raw.clamp(
      SunsetMath.minDurationMinutes,
      SunsetMath.maxDurationMinutes,
    );
  }

  Future<void> setSunsetDurationMinutes(int minutes) async {
    final clamped = minutes.clamp(
      SunsetMath.minDurationMinutes,
      SunsetMath.maxDurationMinutes,
    );
    await _prefs.setInt(_sunsetDurationMinutesKey, clamped);
  }

  Future<void> startManualSunset() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await clearSkip();
    await _prefs.setBool(_isManualSunsetActiveKey, true);
    await _prefs.setInt(_manualSunsetStartTimeKey, nowMs);
    await _prefs.setInt(_activeSessionStartMsKey, nowMs);
  }

  Future<void> stopManualSunset() async {
    await _prefs.setBool(_isManualSunsetActiveKey, false);
    await _prefs.remove(_manualSunsetStartTimeKey);
  }

  /// Epoch millisecond timestamp until which auto-sunset is paused for tonight.
  DateTime? getSkippedUntil() {
    final ms = _prefs.getInt(_skippedUntilMsKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  bool isSkippedNow([DateTime? now]) {
    final until = getSkippedUntil();
    if (until == null) return false;
    return (now ?? DateTime.now()).isBefore(until);
  }

  Future<void> skipUntil(DateTime until) async {
    await _prefs.setInt(_skippedUntilMsKey, until.millisecondsSinceEpoch);
  }

  Future<void> clearSkip() async {
    await _prefs.remove(_skippedUntilMsKey);
  }

  /// Tracks the start of the active wind-down session to compute real duration.
  DateTime? getActiveSessionStart() {
    final ms = _prefs.getInt(_activeSessionStartMsKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> ensureActiveSessionStart(DateTime start) async {
    if (_prefs.getInt(_activeSessionStartMsKey) == null) {
      await _prefs.setInt(
        _activeSessionStartMsKey,
        start.millisecondsSinceEpoch,
      );
    }
  }

  Future<void> clearActiveSessionStart() async {
    await _prefs.remove(_activeSessionStartMsKey);
  }

  /// Deduplication key (e.g. `"2026-12-21"`) preventing duplicate sleep log writes.
  String? get lastLoggedWindowKey => _prefs.getString(_lastLoggedWindowKey);

  Future<void> setLastLoggedWindowKey(String key) async {
    await _prefs.setString(_lastLoggedWindowKey, key);
  }

  bool isModuleEnabled(String moduleKey) => _prefs.getBool(moduleKey) ?? true;

  Future<void> setModuleEnabled(String moduleKey, bool enabled) async {
    await _prefs.setBool(moduleKey, enabled);
  }

  bool get isVisualModuleEnabled => isModuleEnabled(_moduleVisualKey);
  bool get isInteractionModuleEnabled => isModuleEnabled(_moduleInteractionKey);
  bool get isAudioModuleEnabled => isModuleEnabled(_moduleAudioKey);
  bool get isHapticModuleEnabled => isModuleEnabled(_moduleHapticKey);
  bool get isCognitiveModuleEnabled => isModuleEnabled(_moduleCognitiveKey);

  Future<void> setVisualModuleEnabled(bool enabled) =>
      setModuleEnabled(_moduleVisualKey, enabled);
  Future<void> setInteractionModuleEnabled(bool enabled) =>
      setModuleEnabled(_moduleInteractionKey, enabled);
  Future<void> setAudioModuleEnabled(bool enabled) =>
      setModuleEnabled(_moduleAudioKey, enabled);
  Future<void> setHapticModuleEnabled(bool enabled) =>
      setModuleEnabled(_moduleHapticKey, enabled);
  Future<void> setCognitiveModuleEnabled(bool enabled) =>
      setModuleEnabled(_moduleCognitiveKey, enabled);

  /// Whether sunset repeats automatically every night at the scheduled bedtime.
  bool get isAutoSunsetEnabled =>
      _prefs.getBool(_isAutoSunsetEnabledKey) ?? true;

  Future<void> setAutoSunsetEnabled(bool enabled) async {
    await _prefs.setBool(_isAutoSunsetEnabledKey, enabled);
  }

  /// Whether a gentle notification is sent 30 minutes before sunset begins.
  bool get isSunsetReminderEnabled =>
      _prefs.getBool(_isSunsetReminderEnabledKey) ?? true;

  Future<void> setSunsetReminderEnabled(bool enabled) async {
    await _prefs.setBool(_isSunsetReminderEnabledKey, enabled);
  }

  /// Removes all stored preferences from local storage.
  Future<void> clearAll() async {
    await _prefs.clear();
  }
}

/// Provides the initialized `SharedPreferences` instance (overridden in `main.dart`).
@Riverpod(keepAlive: true)
SharedPreferences sharedPreferences(Ref ref) {
  throw UnimplementedError('Initialize this in main.dart');
}

/// Reactive revision counter bumped whenever preferences change so downstream
/// providers and widgets rebuild accurately.
@Riverpod(keepAlive: true)
class PreferencesRevision extends _$PreferencesRevision {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Provides [PreferencesRepository], invalidating dependents whenever
/// [preferencesRevisionProvider] increments.
@Riverpod(keepAlive: true)
PreferencesRepository preferencesRepository(Ref ref) {
  ref.watch(preferencesRevisionProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return PreferencesRepository(prefs);
}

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
  static const _weekendScheduleEnabledKey = 'isWeekendScheduleEnabled';
  static const _weekendBedtimeHourKey = 'weekendBedtimeHour';
  static const _weekendBedtimeMinuteKey = 'weekendBedtimeMinute';
  static const _curvePresetKey = 'curvePreset';
  static const _warmthToneKey = 'warmthTone';
  static const _maxDimPercentIntKey = 'maxDimPercentInt';
  static const _exemptPackagesCsvKey = 'exemptPackagesCsv';
  static const _softenEarlierPackagesCsvKey = 'softenEarlierPackagesCsv';
  static const _isLargeTextEnabledKey = 'isLargeTextEnabled';
  static const _isBreathingHapticsEnabledKey = 'isBreathingHapticsEnabled';
  static const _isMorningReminderEnabledKey = 'isMorningReminderEnabled';
  static const _morningReminderHourKey = 'morningReminderHour';
  static const _morningReminderMinuteKey = 'morningReminderMinute';
  static const _pendingAutoLogsCsvKey = 'pendingAutoLogsCsv';
  static const _lastReflectionDateKey = 'lastReflectionDate';

  static const _isManualSunsetActiveKey = 'isManualSunsetActive';
  static const _manualSunsetStartTimeKey = 'manualSunsetStartTime';
  static const _sunsetDurationMinutesKey = 'sunsetDurationMinutes';
  static const _skippedUntilMsKey = 'skippedUntilMs';
  static const _snoozeUntilMsKey = 'snoozeUntilMs';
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

  DateTime? getBedtime() {
    final hour = _prefs.getInt(_bedtimeHourKey);
    final minute = _prefs.getInt(_bedtimeMinuteKey);
    if (hour == null || minute == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  DateTime? getEffectiveBedtime([DateTime? now]) {
    final reference = now ?? DateTime.now();
    if (isWeekendScheduleEnabled && SunsetMath.isWeekendNight(reference)) {
      final weekend = getWeekendBedtime(reference);
      if (weekend != null) return weekend;
    }
    final hour = _prefs.getInt(_bedtimeHourKey);
    final minute = _prefs.getInt(_bedtimeMinuteKey);
    if (hour == null || minute == null) return null;
    return DateTime(
      reference.year,
      reference.month,
      reference.day,
      hour,
      minute,
    );
  }

  bool get isWeekendScheduleEnabled =>
      _prefs.getBool(_weekendScheduleEnabledKey) ?? false;

  Future<void> setWeekendScheduleEnabled(bool enabled) async {
    await _prefs.setBool(_weekendScheduleEnabledKey, enabled);
  }

  DateTime? getWeekendBedtime([DateTime? now]) {
    final hour = _prefs.getInt(_weekendBedtimeHourKey);
    final minute = _prefs.getInt(_weekendBedtimeMinuteKey);
    if (hour == null || minute == null) return null;
    final ref = now ?? DateTime.now();
    return DateTime(ref.year, ref.month, ref.day, hour, minute);
  }

  Future<void> setWeekendBedtime(int hour, int minute) async {
    await _prefs.setInt(_weekendBedtimeHourKey, hour);
    await _prefs.setInt(_weekendBedtimeMinuteKey, minute);
    await clearSkip();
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

  SunsetCurvePreset get curvePreset =>
      SunsetCurvePreset.fromId(_prefs.getString(_curvePresetKey));

  Future<void> setCurvePreset(SunsetCurvePreset preset) async {
    await _prefs.setString(_curvePresetKey, preset.id);
  }

  WarmthTone get warmthTone =>
      WarmthTone.fromId(_prefs.getString(_warmthToneKey));

  Future<void> setWarmthTone(WarmthTone tone) async {
    await _prefs.setString(_warmthToneKey, tone.id);
  }

  /// Maximum overlay darkness fraction in `[0.20, 0.85]` (default `0.70`).
  ///
  /// Stored as an integer percentage (`20..85`) so native Android reads it
  /// directly from `SharedPreferences` without Flutter's double prefix.
  double get maxDimPercent {
    final defaultInt = (SunsetMath.defaultMaxDimPercent * 100).round();
    final minInt = (SunsetMath.minMaxDimPercent * 100).round();
    final maxInt = (SunsetMath.maxMaxDimPercent * 100).round();
    final raw = _prefs.getInt(_maxDimPercentIntKey) ?? defaultInt;
    return raw.clamp(minInt, maxInt) / 100.0;
  }

  Future<void> setMaxDimPercent(double value) async {
    final clamped = value.clamp(
      SunsetMath.minMaxDimPercent,
      SunsetMath.maxMaxDimPercent,
    );
    await _prefs.setInt(_maxDimPercentIntKey, (clamped * 100).round());
  }

  Set<String> _readCsvSet(String key) {
    final csv = _prefs.getString(key) ?? '';
    return csv
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  Future<void> _writeCsvSet(String key, Set<String> packages) async {
    final clean = packages.map((e) => e.trim()).where((e) => e.isNotEmpty);
    await _prefs.setString(key, clean.join(','));
  }

  Set<String> get exemptPackages => _readCsvSet(_exemptPackagesCsvKey);

  Future<void> setExemptPackages(Set<String> packages) =>
      _writeCsvSet(_exemptPackagesCsvKey, packages);

  Set<String> get softenEarlierPackages =>
      _readCsvSet(_softenEarlierPackagesCsvKey);

  Future<void> setSoftenEarlierPackages(Set<String> packages) =>
      _writeCsvSet(_softenEarlierPackagesCsvKey, packages);

  bool get isLargeTextEnabled =>
      _prefs.getBool(_isLargeTextEnabledKey) ?? false;

  Future<void> setLargeTextEnabled(bool enabled) async {
    await _prefs.setBool(_isLargeTextEnabledKey, enabled);
  }

  bool get isBreathingHapticsEnabled =>
      _prefs.getBool(_isBreathingHapticsEnabledKey) ?? true;

  Future<void> setBreathingHapticsEnabled(bool enabled) async {
    await _prefs.setBool(_isBreathingHapticsEnabledKey, enabled);
  }

  bool get isMorningReminderEnabled =>
      _prefs.getBool(_isMorningReminderEnabledKey) ?? true;

  Future<void> setMorningReminderEnabled(bool enabled) async {
    await _prefs.setBool(_isMorningReminderEnabledKey, enabled);
  }

  int get morningReminderHour => _prefs.getInt(_morningReminderHourKey) ?? 8;
  int get morningReminderMinute =>
      _prefs.getInt(_morningReminderMinuteKey) ?? 30;

  Future<void> setMorningReminderTime(int hour, int minute) async {
    await _prefs.setInt(_morningReminderHourKey, hour);
    await _prefs.setInt(_morningReminderMinuteKey, minute);
  }

  /// Drains pending auto-logged nights written natively on `ACTION_SUNSET_END`.
  /// Format: `"YYYY-MM-DD:minutes,YYYY-MM-DD:minutes"`.
  Future<List<({DateTime date, int minutes})>> consumePendingAutoLogs() async {
    final csv = _prefs.getString(_pendingAutoLogsCsvKey) ?? '';
    if (csv.trim().isEmpty) return const [];
    final results = <({DateTime date, int minutes})>[];
    for (final token in csv.split(',')) {
      final parts = token.trim().split(':');
      if (parts.length != 2) continue;
      final date = DateTime.tryParse(parts[0]);
      final mins = int.tryParse(parts[1]);
      if (date != null && mins != null && mins > 0) {
        results.add((date: date, minutes: mins));
      }
    }
    await _prefs.remove(_pendingAutoLogsCsvKey);
    return results;
  }

  bool get isManualSunsetActive =>
      _prefs.getBool(_isManualSunsetActiveKey) ?? false;

  DateTime? getManualSunsetStartTime() {
    final ms = _prefs.getInt(_manualSunsetStartTimeKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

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
    await clearSnooze();
    await _prefs.setBool(_isManualSunsetActiveKey, true);
    await _prefs.setInt(_manualSunsetStartTimeKey, nowMs);
    await _prefs.setInt(_activeSessionStartMsKey, nowMs);
  }

  Future<void> stopManualSunset() async {
    await _prefs.setBool(_isManualSunsetActiveKey, false);
    await _prefs.remove(_manualSunsetStartTimeKey);
  }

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

  DateTime? getSnoozeUntil() {
    final ms = _prefs.getInt(_snoozeUntilMsKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  bool isSnoozedNow([DateTime? now]) {
    final until = getSnoozeUntil();
    if (until == null) return false;
    return (now ?? DateTime.now()).isBefore(until);
  }

  int snoozeRemainingMinutes([DateTime? now]) {
    final until = getSnoozeUntil();
    if (until == null) return 0;
    final diff = until.difference(now ?? DateTime.now()).inSeconds;
    if (diff <= 0) return 0;
    return (diff / 60.0).ceil();
  }

  Future<void> snoozeForMinutes(int minutes) async {
    final until = DateTime.now().add(Duration(minutes: minutes));
    await _prefs.setInt(_snoozeUntilMsKey, until.millisecondsSinceEpoch);
  }

  Future<void> clearSnooze() async {
    await _prefs.remove(_snoozeUntilMsKey);
  }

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

  bool get isAutoSunsetEnabled =>
      _prefs.getBool(_isAutoSunsetEnabledKey) ?? true;

  Future<void> setAutoSunsetEnabled(bool enabled) async {
    await _prefs.setBool(_isAutoSunsetEnabledKey, enabled);
  }

  bool get isSunsetReminderEnabled =>
      _prefs.getBool(_isSunsetReminderEnabledKey) ?? true;

  Future<void> setSunsetReminderEnabled(bool enabled) async {
    await _prefs.setBool(_isSunsetReminderEnabledKey, enabled);
  }

  Future<void> clearAll() async {
    await _prefs.clear();
  }
}

@Riverpod(keepAlive: true)
SharedPreferences sharedPreferences(Ref ref) {
  throw UnimplementedError('Initialize this in main.dart');
}

@Riverpod(keepAlive: true)
class PreferencesRevision extends _$PreferencesRevision {
  @override
  int build() => 0;

  void bump() => state++;
}

@Riverpod(keepAlive: true)
PreferencesRepository preferencesRepository(Ref ref) {
  ref.watch(preferencesRevisionProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return PreferencesRepository(prefs);
}

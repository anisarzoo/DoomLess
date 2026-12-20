// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'preferences_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the initialized `SharedPreferences` instance (overridden in `main.dart`).

@ProviderFor(sharedPreferences)
final sharedPreferencesProvider = SharedPreferencesProvider._();

/// Provides the initialized `SharedPreferences` instance (overridden in `main.dart`).

final class SharedPreferencesProvider
    extends
        $FunctionalProvider<
          SharedPreferences,
          SharedPreferences,
          SharedPreferences
        >
    with $Provider<SharedPreferences> {
  /// Provides the initialized `SharedPreferences` instance (overridden in `main.dart`).
  SharedPreferencesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sharedPreferencesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sharedPreferencesHash();

  @$internal
  @override
  $ProviderElement<SharedPreferences> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SharedPreferences create(Ref ref) {
    return sharedPreferences(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SharedPreferences value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SharedPreferences>(value),
    );
  }
}

String _$sharedPreferencesHash() => r'e177b88c28f7121d8108c17e36f754d9c6fa63b7';

/// Reactive revision counter bumped whenever preferences change so downstream
/// providers and widgets rebuild accurately.

@ProviderFor(PreferencesRevision)
final preferencesRevisionProvider = PreferencesRevisionProvider._();

/// Reactive revision counter bumped whenever preferences change so downstream
/// providers and widgets rebuild accurately.
final class PreferencesRevisionProvider
    extends $NotifierProvider<PreferencesRevision, int> {
  /// Reactive revision counter bumped whenever preferences change so downstream
  /// providers and widgets rebuild accurately.
  PreferencesRevisionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'preferencesRevisionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$preferencesRevisionHash();

  @$internal
  @override
  PreferencesRevision create() => PreferencesRevision();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$preferencesRevisionHash() =>
    r'db2445588d6d16f92e83a5ee596cf7ce141ee45d';

/// Reactive revision counter bumped whenever preferences change so downstream
/// providers and widgets rebuild accurately.

abstract class _$PreferencesRevision extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Provides [PreferencesRepository], invalidating dependents whenever
/// [preferencesRevisionProvider] increments.

@ProviderFor(preferencesRepository)
final preferencesRepositoryProvider = PreferencesRepositoryProvider._();

/// Provides [PreferencesRepository], invalidating dependents whenever
/// [preferencesRevisionProvider] increments.

final class PreferencesRepositoryProvider
    extends
        $FunctionalProvider<
          PreferencesRepository,
          PreferencesRepository,
          PreferencesRepository
        >
    with $Provider<PreferencesRepository> {
  /// Provides [PreferencesRepository], invalidating dependents whenever
  /// [preferencesRevisionProvider] increments.
  PreferencesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'preferencesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$preferencesRepositoryHash();

  @$internal
  @override
  $ProviderElement<PreferencesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PreferencesRepository create(Ref ref) {
    return preferencesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PreferencesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PreferencesRepository>(value),
    );
  }
}

String _$preferencesRepositoryHash() =>
    r'94f9febff1b4f8555d37cfb8658e1990151f5b2d';

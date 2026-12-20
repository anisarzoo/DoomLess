// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sunset_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Computes multi-sensory intervention parameters from the active sunset state
/// and current module toggle settings.

@ProviderFor(sunsetInterventionBundle)
final sunsetInterventionBundleProvider = SunsetInterventionBundleProvider._();

/// Computes multi-sensory intervention parameters from the active sunset state
/// and current module toggle settings.

final class SunsetInterventionBundleProvider
    extends
        $FunctionalProvider<
          SunsetInterventionBundle,
          SunsetInterventionBundle,
          SunsetInterventionBundle
        >
    with $Provider<SunsetInterventionBundle> {
  /// Computes multi-sensory intervention parameters from the active sunset state
  /// and current module toggle settings.
  SunsetInterventionBundleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sunsetInterventionBundleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sunsetInterventionBundleHash();

  @$internal
  @override
  $ProviderElement<SunsetInterventionBundle> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SunsetInterventionBundle create(Ref ref) {
    return sunsetInterventionBundle(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SunsetInterventionBundle value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SunsetInterventionBundle>(value),
    );
  }
}

String _$sunsetInterventionBundleHash() =>
    r'2ae54769a2f7271f07c2f1a693b04484c6a2f16d';

/// Core state machine orchestrating scheduled, manual, and preview sunset curves.

@ProviderFor(SunsetEngine)
final sunsetEngineProvider = SunsetEngineProvider._();

/// Core state machine orchestrating scheduled, manual, and preview sunset curves.
final class SunsetEngineProvider
    extends $NotifierProvider<SunsetEngine, SunsetState> {
  /// Core state machine orchestrating scheduled, manual, and preview sunset curves.
  SunsetEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sunsetEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sunsetEngineHash();

  @$internal
  @override
  SunsetEngine create() => SunsetEngine();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SunsetState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SunsetState>(value),
    );
  }
}

String _$sunsetEngineHash() => r'2f0d0f85835b6fb923cb7bee14a7f35d6bea7402';

/// Core state machine orchestrating scheduled, manual, and preview sunset curves.

abstract class _$SunsetEngine extends $Notifier<SunsetState> {
  SunsetState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SunsetState, SunsetState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SunsetState, SunsetState>,
              SunsetState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

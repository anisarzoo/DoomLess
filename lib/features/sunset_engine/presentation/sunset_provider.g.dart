// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sunset_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sunsetInterventionBundle)
final sunsetInterventionBundleProvider = SunsetInterventionBundleProvider._();

final class SunsetInterventionBundleProvider
    extends
        $FunctionalProvider<
          SunsetInterventionBundle,
          SunsetInterventionBundle,
          SunsetInterventionBundle
        >
    with $Provider<SunsetInterventionBundle> {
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
    r'5e260f67d03b88c7c38568d57431c79784227e09';

@ProviderFor(SunsetEngine)
final sunsetEngineProvider = SunsetEngineProvider._();

final class SunsetEngineProvider
    extends $NotifierProvider<SunsetEngine, SunsetState> {
  SunsetEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sunsetEngineProvider',
        isAutoDispose: true,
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

String _$sunsetEngineHash() => r'a028b012428d0f1b313c913474f8942647004d2e';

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

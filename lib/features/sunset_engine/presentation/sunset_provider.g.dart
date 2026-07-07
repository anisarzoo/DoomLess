// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sunset_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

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

String _$sunsetEngineHash() => r'7ddc521b1b26f90ce6eddf349252f7b76288c307';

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

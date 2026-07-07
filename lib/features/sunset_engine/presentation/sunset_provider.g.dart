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
    extends $NotifierProvider<SunsetEngine, double> {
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
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$sunsetEngineHash() => r'df9ea82d3dc942a6293b5b520e56328a8fb9b123';

abstract class _$SunsetEngine extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

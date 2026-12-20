// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ambient_sound_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides a managed [AmbientSoundService] disposed with its container.

@ProviderFor(ambientSoundService)
final ambientSoundServiceProvider = AmbientSoundServiceProvider._();

/// Provides a managed [AmbientSoundService] disposed with its container.

final class AmbientSoundServiceProvider
    extends
        $FunctionalProvider<
          AmbientSoundService,
          AmbientSoundService,
          AmbientSoundService
        >
    with $Provider<AmbientSoundService> {
  /// Provides a managed [AmbientSoundService] disposed with its container.
  AmbientSoundServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ambientSoundServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ambientSoundServiceHash();

  @$internal
  @override
  $ProviderElement<AmbientSoundService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AmbientSoundService create(Ref ref) {
    return ambientSoundService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AmbientSoundService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AmbientSoundService>(value),
    );
  }
}

String _$ambientSoundServiceHash() =>
    r'9386bfef9b79ebaf3e1e206b2424b4a49d899427';

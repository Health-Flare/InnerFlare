// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cycle_insights_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cycleInsights)
final cycleInsightsProvider = CycleInsightsProvider._();

final class CycleInsightsProvider
    extends
        $FunctionalProvider<
          AsyncValue<CycleInsights>,
          CycleInsights,
          FutureOr<CycleInsights>
        >
    with $FutureModifier<CycleInsights>, $FutureProvider<CycleInsights> {
  CycleInsightsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cycleInsightsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cycleInsightsHash();

  @$internal
  @override
  $FutureProviderElement<CycleInsights> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CycleInsights> create(Ref ref) {
    return cycleInsights(ref);
  }
}

String _$cycleInsightsHash() => r'805f283b3b3e8b766bdce4bd55ec8b9599046876';

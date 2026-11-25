// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'special_orders_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(SpecialOrdersScopeNotifier)
final specialOrdersScopeProvider = SpecialOrdersScopeNotifierProvider._();

final class SpecialOrdersScopeNotifierProvider
    extends $NotifierProvider<SpecialOrdersScopeNotifier, SpecialOrdersScope?> {
  SpecialOrdersScopeNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'specialOrdersScopeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$specialOrdersScopeNotifierHash();

  @$internal
  @override
  SpecialOrdersScopeNotifier create() => SpecialOrdersScopeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpecialOrdersScope? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpecialOrdersScope?>(value),
    );
  }
}

String _$specialOrdersScopeNotifierHash() =>
    r'e55a8ca5548311e3a92aa16126db27e750fd08a9';

abstract class _$SpecialOrdersScopeNotifier
    extends $Notifier<SpecialOrdersScope?> {
  SpecialOrdersScope? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SpecialOrdersScope?, SpecialOrdersScope?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SpecialOrdersScope?, SpecialOrdersScope?>,
              SpecialOrdersScope?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(specialOrdersRepository)
final specialOrdersRepositoryProvider = SpecialOrdersRepositoryProvider._();

final class SpecialOrdersRepositoryProvider
    extends
        $FunctionalProvider<
          SpecialOrdersRepository,
          SpecialOrdersRepository,
          SpecialOrdersRepository
        >
    with $Provider<SpecialOrdersRepository> {
  SpecialOrdersRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'specialOrdersRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$specialOrdersRepositoryHash();

  @$internal
  @override
  $ProviderElement<SpecialOrdersRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SpecialOrdersRepository create(Ref ref) {
    return specialOrdersRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpecialOrdersRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpecialOrdersRepository>(value),
    );
  }
}

String _$specialOrdersRepositoryHash() =>
    r'66a02fc60caf03aa518a7f61e55a7922bf88a1e0';

@ProviderFor(specialOrdersDraftStorage)
final specialOrdersDraftStorageProvider = SpecialOrdersDraftStorageProvider._();

final class SpecialOrdersDraftStorageProvider
    extends
        $FunctionalProvider<
          SpecialOrdersDraftStorage,
          SpecialOrdersDraftStorage,
          SpecialOrdersDraftStorage
        >
    with $Provider<SpecialOrdersDraftStorage> {
  SpecialOrdersDraftStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'specialOrdersDraftStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$specialOrdersDraftStorageHash();

  @$internal
  @override
  $ProviderElement<SpecialOrdersDraftStorage> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SpecialOrdersDraftStorage create(Ref ref) {
    return specialOrdersDraftStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpecialOrdersDraftStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpecialOrdersDraftStorage>(value),
    );
  }
}

String _$specialOrdersDraftStorageHash() =>
    r'aedef6a801bf4d4831ffb909216ba187e3576773';

@ProviderFor(MySpecialOrdersRequestsController)
final mySpecialOrdersRequestsControllerProvider =
    MySpecialOrdersRequestsControllerProvider._();

final class MySpecialOrdersRequestsControllerProvider
    extends
        $AsyncNotifierProvider<
          MySpecialOrdersRequestsController,
          PaginatedRequestsState
        > {
  MySpecialOrdersRequestsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mySpecialOrdersRequestsControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$mySpecialOrdersRequestsControllerHash();

  @$internal
  @override
  MySpecialOrdersRequestsController create() =>
      MySpecialOrdersRequestsController();
}

String _$mySpecialOrdersRequestsControllerHash() =>
    r'7221455ee8f30994600b5f18f339bc600d36e84d';

abstract class _$MySpecialOrdersRequestsController
    extends $AsyncNotifier<PaginatedRequestsState> {
  FutureOr<PaginatedRequestsState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<PaginatedRequestsState>, PaginatedRequestsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginatedRequestsState>,
                PaginatedRequestsState
              >,
              AsyncValue<PaginatedRequestsState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(MyConfirmedSpecialOrdersController)
final myConfirmedSpecialOrdersControllerProvider =
    MyConfirmedSpecialOrdersControllerProvider._();

final class MyConfirmedSpecialOrdersControllerProvider
    extends
        $AsyncNotifierProvider<
          MyConfirmedSpecialOrdersController,
          PaginatedConfirmedOrdersState
        > {
  MyConfirmedSpecialOrdersControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myConfirmedSpecialOrdersControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$myConfirmedSpecialOrdersControllerHash();

  @$internal
  @override
  MyConfirmedSpecialOrdersController create() =>
      MyConfirmedSpecialOrdersController();
}

String _$myConfirmedSpecialOrdersControllerHash() =>
    r'038ea606de3cb87e7c9bd5f0308843cc0b6919a0';

abstract class _$MyConfirmedSpecialOrdersController
    extends $AsyncNotifier<PaginatedConfirmedOrdersState> {
  FutureOr<PaginatedConfirmedOrdersState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PaginatedConfirmedOrdersState>,
              PaginatedConfirmedOrdersState
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginatedConfirmedOrdersState>,
                PaginatedConfirmedOrdersState
              >,
              AsyncValue<PaginatedConfirmedOrdersState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(specialOrderRequestDetail)
final specialOrderRequestDetailProvider = SpecialOrderRequestDetailFamily._();

final class SpecialOrderRequestDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<SpecialOrderRequestModel?>,
          SpecialOrderRequestModel?,
          FutureOr<SpecialOrderRequestModel?>
        >
    with
        $FutureModifier<SpecialOrderRequestModel?>,
        $FutureProvider<SpecialOrderRequestModel?> {
  SpecialOrderRequestDetailProvider._({
    required SpecialOrderRequestDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'specialOrderRequestDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$specialOrderRequestDetailHash();

  @override
  String toString() {
    return r'specialOrderRequestDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<SpecialOrderRequestModel?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SpecialOrderRequestModel?> create(Ref ref) {
    final argument = this.argument as String;
    return specialOrderRequestDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SpecialOrderRequestDetailProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$specialOrderRequestDetailHash() =>
    r'f09e10dbfae50943ef8255fbbce39d91a4ac197f';

final class SpecialOrderRequestDetailFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<SpecialOrderRequestModel?>, String> {
  SpecialOrderRequestDetailFamily._()
    : super(
        retry: null,
        name: r'specialOrderRequestDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SpecialOrderRequestDetailProvider call(String id) =>
      SpecialOrderRequestDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'specialOrderRequestDetailProvider';
}

@ProviderFor(confirmedSpecialOrderDetail)
final confirmedSpecialOrderDetailProvider =
    ConfirmedSpecialOrderDetailFamily._();

final class ConfirmedSpecialOrderDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<ConfirmedSpecialOrderModel?>,
          ConfirmedSpecialOrderModel?,
          FutureOr<ConfirmedSpecialOrderModel?>
        >
    with
        $FutureModifier<ConfirmedSpecialOrderModel?>,
        $FutureProvider<ConfirmedSpecialOrderModel?> {
  ConfirmedSpecialOrderDetailProvider._({
    required ConfirmedSpecialOrderDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'confirmedSpecialOrderDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$confirmedSpecialOrderDetailHash();

  @override
  String toString() {
    return r'confirmedSpecialOrderDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ConfirmedSpecialOrderModel?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ConfirmedSpecialOrderModel?> create(Ref ref) {
    final argument = this.argument as String;
    return confirmedSpecialOrderDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ConfirmedSpecialOrderDetailProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$confirmedSpecialOrderDetailHash() =>
    r'8dab008b5fc8ee840359a2ebbeac5663ffa6d3ad';

final class ConfirmedSpecialOrderDetailFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<ConfirmedSpecialOrderModel?>,
          String
        > {
  ConfirmedSpecialOrderDetailFamily._()
    : super(
        retry: null,
        name: r'confirmedSpecialOrderDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ConfirmedSpecialOrderDetailProvider call(String id) =>
      ConfirmedSpecialOrderDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'confirmedSpecialOrderDetailProvider';
}

@ProviderFor(confirmedSpecialOrderForRequest)
final confirmedSpecialOrderForRequestProvider =
    ConfirmedSpecialOrderForRequestFamily._();

final class ConfirmedSpecialOrderForRequestProvider
    extends
        $FunctionalProvider<
          AsyncValue<ConfirmedSpecialOrderModel?>,
          ConfirmedSpecialOrderModel?,
          FutureOr<ConfirmedSpecialOrderModel?>
        >
    with
        $FutureModifier<ConfirmedSpecialOrderModel?>,
        $FutureProvider<ConfirmedSpecialOrderModel?> {
  ConfirmedSpecialOrderForRequestProvider._({
    required ConfirmedSpecialOrderForRequestFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'confirmedSpecialOrderForRequestProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$confirmedSpecialOrderForRequestHash();

  @override
  String toString() {
    return r'confirmedSpecialOrderForRequestProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ConfirmedSpecialOrderModel?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ConfirmedSpecialOrderModel?> create(Ref ref) {
    final argument = this.argument as String;
    return confirmedSpecialOrderForRequest(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ConfirmedSpecialOrderForRequestProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$confirmedSpecialOrderForRequestHash() =>
    r'5ec1343cfd50611c7328c8c656f40e9a1a6a73b9';

final class ConfirmedSpecialOrderForRequestFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<ConfirmedSpecialOrderModel?>,
          String
        > {
  ConfirmedSpecialOrderForRequestFamily._()
    : super(
        retry: null,
        name: r'confirmedSpecialOrderForRequestProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ConfirmedSpecialOrderForRequestProvider call(String requestId) =>
      ConfirmedSpecialOrderForRequestProvider._(
        argument: requestId,
        from: this,
      );

  @override
  String toString() => r'confirmedSpecialOrderForRequestProvider';
}

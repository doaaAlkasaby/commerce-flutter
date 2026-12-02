// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'similar_products_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(productRepository)
final productRepositoryProvider = ProductRepositoryProvider._();

final class ProductRepositoryProvider
    extends
        $FunctionalProvider<
          ProductRepository,
          ProductRepository,
          ProductRepository
        >
    with $Provider<ProductRepository> {
  ProductRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProductRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProductRepository create(Ref ref) {
    return productRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductRepository>(value),
    );
  }
}

String _$productRepositoryHash() => r'8965f37ff5305cd3444022da9bc281a61ead29b8';

@ProviderFor(productRecommendations)
final productRecommendationsProvider = ProductRecommendationsFamily._();

final class ProductRecommendationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductRecommendationsResultModel>,
          ProductRecommendationsResultModel,
          FutureOr<ProductRecommendationsResultModel>
        >
    with
        $FutureModifier<ProductRecommendationsResultModel>,
        $FutureProvider<ProductRecommendationsResultModel> {
  ProductRecommendationsProvider._({
    required ProductRecommendationsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productRecommendationsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productRecommendationsHash();

  @override
  String toString() {
    return r'productRecommendationsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ProductRecommendationsResultModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductRecommendationsResultModel> create(Ref ref) {
    final argument = this.argument as String;
    return productRecommendations(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProductRecommendationsProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productRecommendationsHash() =>
    r'5a435303fdcf138f284b8c21b35fe95a53fc8c14';

final class ProductRecommendationsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<ProductRecommendationsResultModel>,
          String
        > {
  ProductRecommendationsFamily._()
    : super(
        retry: null,
        name: r'productRecommendationsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  ProductRecommendationsProvider call(String productId) =>
      ProductRecommendationsProvider._(argument: productId, from: this);

  @override
  String toString() => r'productRecommendationsProvider';
}

@ProviderFor(similarProducts)
final similarProductsProvider = SimilarProductsFamily._();

final class SimilarProductsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductModel>>,
          List<ProductModel>,
          FutureOr<List<ProductModel>>
        >
    with
        $FutureModifier<List<ProductModel>>,
        $FutureProvider<List<ProductModel>> {
  SimilarProductsProvider._({
    required SimilarProductsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'similarProductsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$similarProductsHash();

  @override
  String toString() {
    return r'similarProductsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ProductModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    final argument = this.argument as String;
    return similarProducts(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SimilarProductsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$similarProductsHash() => r'2404774ef0b4cb59ae6a261ffd28293f8cad77a2';

final class SimilarProductsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ProductModel>>, String> {
  SimilarProductsFamily._()
    : super(
        retry: null,
        name: r'similarProductsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  SimilarProductsProvider call(String productId) =>
      SimilarProductsProvider._(argument: productId, from: this);

  @override
  String toString() => r'similarProductsProvider';
}

@ProviderFor(complementaryProducts)
final complementaryProductsProvider = ComplementaryProductsFamily._();

final class ComplementaryProductsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductModel>>,
          List<ProductModel>,
          FutureOr<List<ProductModel>>
        >
    with
        $FutureModifier<List<ProductModel>>,
        $FutureProvider<List<ProductModel>> {
  ComplementaryProductsProvider._({
    required ComplementaryProductsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'complementaryProductsProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$complementaryProductsHash();

  @override
  String toString() {
    return r'complementaryProductsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ProductModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    final argument = this.argument as String;
    return complementaryProducts(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ComplementaryProductsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$complementaryProductsHash() =>
    r'2d25c0667ccd8957063821bc5a1540dae24d678a';

final class ComplementaryProductsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ProductModel>>, String> {
  ComplementaryProductsFamily._()
    : super(
        retry: null,
        name: r'complementaryProductsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  ComplementaryProductsProvider call(String productId) =>
      ComplementaryProductsProvider._(argument: productId, from: this);

  @override
  String toString() => r'complementaryProductsProvider';
}

@ProviderFor(CartSourceProductIds)
final cartSourceProductIdsProvider = CartSourceProductIdsProvider._();

final class CartSourceProductIdsProvider
    extends $NotifierProvider<CartSourceProductIds, Set<String>> {
  CartSourceProductIdsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cartSourceProductIdsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartSourceProductIdsHash();

  @$internal
  @override
  CartSourceProductIds create() => CartSourceProductIds();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$cartSourceProductIdsHash() =>
    r'9e944ca86ecb35a299d2bfac2863a9e28d70abbd';

abstract class _$CartSourceProductIds extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(CartRecommendations)
final cartRecommendationsProvider = CartRecommendationsProvider._();

final class CartRecommendationsProvider
    extends $AsyncNotifierProvider<CartRecommendations, List<ProductModel>> {
  CartRecommendationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cartRecommendationsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cartRecommendationsHash();

  @$internal
  @override
  CartRecommendations create() => CartRecommendations();
}

String _$cartRecommendationsHash() =>
    r'34a796407e3c568340104332fcfe915c23b04061';

abstract class _$CartRecommendations
    extends $AsyncNotifier<List<ProductModel>> {
  FutureOr<List<ProductModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<ProductModel>>, List<ProductModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<ProductModel>>, List<ProductModel>>,
              AsyncValue<List<ProductModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

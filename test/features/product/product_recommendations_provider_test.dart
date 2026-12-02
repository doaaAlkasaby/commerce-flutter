import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/core/network/session_coordinator.dart';
import 'package:ecommerce/features/cart/models/cart_model.dart';
import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce/features/home/models/home_response_model.dart';
import 'package:ecommerce/features/product/data/product_repository.dart';
import 'package:ecommerce/features/product/presentation/providers/similar_products_provider.dart';
import 'package:ecommerce/features/storefront/models/storefront_model.dart';
import 'package:ecommerce/features/storefront/presentation/providers/storefront_provider.dart';
import 'package:ecommerce/main.dart';

class MockProductRepository implements ProductRepository {
  int requestCount = 0;
  int cartRequestCount = 0;
  bool lastIncludeComplementary = false;

  @override
  Future<ProductRecommendationsResultModel> getRecommendations(
    String productId, {
    int limit = 8,
    bool includeComplementary = true,
    int complementaryLimit = 6,
  }) async {
    requestCount++;
    lastIncludeComplementary = includeComplementary;

    return ProductRecommendationsResultModel(
      similarEnabled: true,
      similarItems: [
        ProductModel.fromJson({
          'id': 'sim-1',
          'name': 'Similar Item 1',
          'slug': 'sim-1',
          'price': {'basePrice': '10.000', 'finalPrice': '10.000'},
        }),
      ],
      complementaryEnabled: includeComplementary,
      complementaryItems: includeComplementary
          ? [
              ProductModel.fromJson({
                'id': 'comp-1',
                'name': 'Comp Item 1',
                'slug': 'comp-1',
                'price': {'basePrice': '5.000', 'finalPrice': '5.000'},
              }),
            ]
          : const [],
    );
  }

  @override
  Future<SimilarProductsResultModel> getCartRecommendations({
    int limit = 15,
  }) async {
    cartRequestCount++;
    return SimilarProductsResultModel(
      enabled: true,
      items: [
        ProductModel.fromJson({
          'id': 'comp-cart-1',
          'name': 'Cart Comp Item 1',
          'slug': 'comp-cart-1',
          'price': {'basePrice': '8.000', 'finalPrice': '8.000'},
        }),
      ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuthTokenNotifier extends AuthTokenNotifier {
  String? initialToken;
  FakeAuthTokenNotifier([this.initialToken]);

  @override
  String? build() => initialToken;

  void updateTokenForTest(String? newToken) {
    initialToken = newToken;
    state = newToken;
  }
}

class TestCartNotifier extends CartNotifier {
  CartModel currentCart;
  TestCartNotifier(this.currentCart);

  @override
  Future<CartModel> build() async {
    return currentCart;
  }

  void updateCartState(CartModel newCart) {
    currentCart = newCart;
    state = AsyncValue.data(newCart);
  }
}

class FakeCredentialStorage implements CredentialStorage {
  String? accessToken;
  String? refreshToken;

  FakeCredentialStorage([this.accessToken, this.refreshToken]);

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<bool> writeCredentials(String access, String? refresh) async {
    accessToken = access;
    refreshToken = refresh;
    return true;
  }

  @override
  Future<bool> clearCredentials() async {
    accessToken = null;
    refreshToken = null;
    return true;
  }

  @override
  Future<void> migrateLegacyCredentials(SharedPreferences prefs) async {}
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    sharedPreferences = await SharedPreferences.getInstance();
  });

  group('ProductRecommendationsProvider Unit Tests', () {
    test(
      '1. Both settings disabled yields zero recommendation requests',
      () async {
        final mockRepo = MockProductRepository();
        final disabledStorefront = StorefrontModel.fromJson({
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store 1',
          'currency': 'KWD',
          'settings': {
            'showSimilarProducts': false,
            'showComplementaryProducts': false,
          },
        });

        final container = ProviderContainer(
          overrides: [
            storefrontProvider.overrideWith(
              (ref) => Future.value(disabledStorefront),
            ),
            productRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(
          productRecommendationsProvider('prod-1'),
          (_, __) {},
        );
        final result = await container.read(
          productRecommendationsProvider('prod-1').future,
        );
        sub.close();

        expect(result.similarEnabled, isFalse);
        expect(result.complementaryEnabled, isFalse);
        expect(mockRepo.requestCount, equals(0));
      },
    );

    test(
      '2. Both settings enabled executes exactly ONE shared opt-in request',
      () async {
        final mockRepo = MockProductRepository();
        final enabledStorefront = StorefrontModel.fromJson({
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store 1',
          'currency': 'KWD',
          'settings': {
            'showSimilarProducts': true,
            'showComplementaryProducts': true,
          },
        });

        final container = ProviderContainer(
          overrides: [
            storefrontProvider.overrideWith(
              (ref) => Future.value(enabledStorefront),
            ),
            productRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        final subRecs = container.listen(
          productRecommendationsProvider('prod-1'),
          (_, __) {},
        );
        final subSim = container.listen(
          similarProductsProvider('prod-1'),
          (_, __) {},
        );
        final subComp = container.listen(
          complementaryProductsProvider('prod-1'),
          (_, __) {},
        );

        final similar = await container.read(
          similarProductsProvider('prod-1').future,
        );
        final complementary = await container.read(
          complementaryProductsProvider('prod-1').future,
        );

        subRecs.close();
        subSim.close();
        subComp.close();

        expect(mockRepo.requestCount, equals(1)); // Shared single request!
        expect(mockRepo.lastIncludeComplementary, isTrue);
        expect(similar.length, equals(1));
        expect(similar.first.id, equals('sim-1'));
        expect(complementary.length, equals(1));
        expect(complementary.first.id, equals('comp-1'));
      },
    );

    test(
      '3. Similar-only setting executes legacy request (includeComplementary=false)',
      () async {
        final mockRepo = MockProductRepository();
        final similarOnlyStorefront = StorefrontModel.fromJson({
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store 1',
          'currency': 'KWD',
          'settings': {
            'showSimilarProducts': true,
            'showComplementaryProducts': false,
          },
        });

        final container = ProviderContainer(
          overrides: [
            storefrontProvider.overrideWith(
              (ref) => Future.value(similarOnlyStorefront),
            ),
            productRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(
          productRecommendationsProvider('prod-1'),
          (_, __) {},
        );
        final result = await container.read(
          productRecommendationsProvider('prod-1').future,
        );
        sub.close();

        expect(mockRepo.requestCount, equals(1));
        expect(mockRepo.lastIncludeComplementary, isFalse); // Legacy request!
        expect(result.similarEnabled, isTrue);
        expect(result.complementaryEnabled, isFalse);
        expect(result.similarItems.length, equals(1));
        expect(result.complementaryItems, isEmpty);
      },
    );

    test(
      '4. Complementary-only setting executes opt-in request and returns only complementary items',
      () async {
        final mockRepo = MockProductRepository();
        final compOnlyStorefront = StorefrontModel.fromJson({
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store 1',
          'currency': 'KWD',
          'settings': {
            'showSimilarProducts': false,
            'showComplementaryProducts': true,
          },
        });

        final container = ProviderContainer(
          overrides: [
            storefrontProvider.overrideWith(
              (ref) => Future.value(compOnlyStorefront),
            ),
            productRepositoryProvider.overrideWithValue(mockRepo),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(
          productRecommendationsProvider('prod-1'),
          (_, __) {},
        );
        final result = await container.read(
          productRecommendationsProvider('prod-1').future,
        );
        sub.close();

        expect(mockRepo.requestCount, equals(1));
        expect(mockRepo.lastIncludeComplementary, isTrue);
        expect(result.similarEnabled, isFalse);
        expect(result.complementaryEnabled, isTrue);
        expect(result.similarItems, isEmpty);
        expect(result.complementaryItems.length, equals(1));
      },
    );

    test('5. StorefrontModel showCartRecommendations helper rules', () {
      final enabledJson = {
        'id': 'tenant-1',
        'slug': 'pharmacy',
        'name': 'Health Pharmacy',
        'currency': 'KWD',
        'settings': {'showCartRecommendations': true},
      };
      expect(
        StorefrontModel.fromJson(enabledJson).showCartRecommendations,
        isTrue,
      );

      final disabledJson = {
        'id': 'tenant-1',
        'slug': 'pharmacy',
        'name': 'Health Pharmacy',
        'currency': 'KWD',
        'settings': {'showCartRecommendations': false},
      };
      expect(
        StorefrontModel.fromJson(disabledJson).showCartRecommendations,
        isFalse,
      );

      final missingJson = {
        'id': 'tenant-1',
        'slug': 'pharmacy',
        'name': 'Health Pharmacy',
        'currency': 'KWD',
        'settings': {},
      };
      expect(
        StorefrontModel.fromJson(missingJson).showCartRecommendations,
        isTrue,
      );

      final malformedJson = {
        'id': 'tenant-1',
        'slug': 'pharmacy',
        'name': 'Health Pharmacy',
        'currency': 'KWD',
        'settings': {'showCartRecommendations': 'invalid'},
      };
      expect(
        StorefrontModel.fromJson(malformedJson).showCartRecommendations,
        isFalse,
      );
    });

    test(
      '6. PR.3C.1 — Quantity changes do NOT trigger additional Cart Recommendations API requests',
      () async {
        final mockRepo = MockProductRepository();
        final enabledStorefront = StorefrontModel.fromJson({
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store 1',
          'currency': 'KWD',
          'settings': {'showCartRecommendations': true},
        });

        final initialCart = CartModel.fromJson({
          'id': 'cart-1',
          'subtotal': '10.000',
          'total': '10.000',
          'itemCount': 1,
          'items': [
            {
              'id': 'item-1',
              'quantity': 1,
              'unitPrice': '10.000',
              'totalPrice': '10.000',
              'variant': {
                'id': 'var-1',
                'sku': 'SKU-1',
                'price': '10.000',
                'product': {
                  'id': 'prod-10',
                  'name': 'Product 10',
                  'slug': 'prod-10',
                  'basePrice': '10.000',
                },
                'images': [],
              },
            },
          ],
        });

        final storage = FakeCredentialStorage('user-token', 'refresh-token');
        final coordinator = SessionCoordinator(storage);
        await coordinator.restoreSession();

        final testCartNotifier = TestCartNotifier(initialCart);

        final container = ProviderContainer(
          overrides: [
            sessionCoordinatorProvider.overrideWithValue(coordinator),
            authTokenProvider.overrideWith(
              () => FakeAuthTokenNotifier('user-token'),
            ),
            storefrontProvider.overrideWith(
              (ref) => Future.value(enabledStorefront),
            ),
            productRepositoryProvider.overrideWithValue(mockRepo),
            cartProvider.overrideWith(() => testCartNotifier),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(cartRecommendationsProvider, (_, __) {});

        await container.read(cartProvider.future);
        final initialResult = await container.read(
          cartRecommendationsProvider.future,
        );
        expect(initialResult.length, equals(1));
        expect(mockRepo.cartRequestCount, equals(1)); // Initial load = 1 request

        // 1. Increase quantity from 1 to 2
        final updatedCartQty2 = CartModel.fromJson({
          'id': 'cart-1',
          'subtotal': '20.000',
          'total': '20.000',
          'itemCount': 2,
          'items': [
            {
              'id': 'item-1',
              'quantity': 2,
              'unitPrice': '10.000',
              'totalPrice': '20.000',
              'variant': {
                'id': 'var-1',
                'sku': 'SKU-1',
                'price': '10.000',
                'product': {
                  'id': 'prod-10',
                  'name': 'Product 10',
                  'slug': 'prod-10',
                  'basePrice': '10.000',
                },
                'images': [],
              },
            },
          ],
        });

        testCartNotifier.updateCartState(updatedCartQty2);
        await container.read(cartRecommendationsProvider.future);
        expect(mockRepo.cartRequestCount, equals(1)); // 0 additional requests!

        // 2. Increase quantity from 2 to 5
        final updatedCartQty5 = CartModel.fromJson({
          'id': 'cart-1',
          'subtotal': '50.000',
          'total': '50.000',
          'itemCount': 5,
          'items': [
            {
              'id': 'item-1',
              'quantity': 5,
              'unitPrice': '10.000',
              'totalPrice': '50.000',
              'variant': {
                'id': 'var-1',
                'sku': 'SKU-1',
                'price': '10.000',
                'product': {
                  'id': 'prod-10',
                  'name': 'Product 10',
                  'slug': 'prod-10',
                  'basePrice': '10.000',
                },
                'images': [],
              },
            },
          ],
        });

        testCartNotifier.updateCartState(updatedCartQty5);
        await container.read(cartRecommendationsProvider.future);
        expect(mockRepo.cartRequestCount, equals(1)); // 0 additional requests!

        sub.close();
      },
    );

    test(
      '7. PR.3C.1 — Adding a genuinely new Product ID triggers 1 recommendation request',
      () async {
        final mockRepo = MockProductRepository();
        final enabledStorefront = StorefrontModel.fromJson({
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store 1',
          'currency': 'KWD',
          'settings': {'showCartRecommendations': true},
        });

        final initialCart = CartModel.fromJson({
          'id': 'cart-1',
          'subtotal': '10.000',
          'total': '10.000',
          'itemCount': 1,
          'items': [
            {
              'id': 'item-1',
              'quantity': 1,
              'unitPrice': '10.000',
              'totalPrice': '10.000',
              'variant': {
                'id': 'var-1',
                'sku': 'SKU-1',
                'price': '10.000',
                'product': {
                  'id': 'prod-10',
                  'name': 'Product 10',
                  'slug': 'prod-10',
                  'basePrice': '10.000',
                },
                'images': [],
              },
            },
          ],
        });

        final storage = FakeCredentialStorage('user-token', 'refresh-token');
        final coordinator = SessionCoordinator(storage);
        await coordinator.restoreSession();

        final testCartNotifier = TestCartNotifier(initialCart);

        final container = ProviderContainer(
          overrides: [
            sessionCoordinatorProvider.overrideWithValue(coordinator),
            authTokenProvider.overrideWith(
              () => FakeAuthTokenNotifier('user-token'),
            ),
            storefrontProvider.overrideWith(
              (ref) => Future.value(enabledStorefront),
            ),
            productRepositoryProvider.overrideWithValue(mockRepo),
            cartProvider.overrideWith(() => testCartNotifier),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(cartRecommendationsProvider, (_, __) {});

        await container.read(cartProvider.future);
        await container.read(cartRecommendationsProvider.future);
        expect(mockRepo.cartRequestCount, equals(1)); // Initial load

        // Add a NEW product ID prod-20
        final cartWithNewProduct = CartModel.fromJson({
          'id': 'cart-1',
          'subtotal': '25.000',
          'total': '25.000',
          'itemCount': 2,
          'items': [
            {
              'id': 'item-1',
              'quantity': 1,
              'unitPrice': '10.000',
              'totalPrice': '10.000',
              'variant': {
                'id': 'var-1',
                'sku': 'SKU-1',
                'price': '10.000',
                'product': {
                  'id': 'prod-10',
                  'name': 'Product 10',
                  'slug': 'prod-10',
                  'basePrice': '10.000',
                },
                'images': [],
              },
            },
            {
              'id': 'item-2',
              'quantity': 1,
              'unitPrice': '15.000',
              'totalPrice': '15.000',
              'variant': {
                'id': 'var-20',
                'sku': 'SKU-20',
                'price': '15.000',
                'product': {
                  'id': 'prod-20',
                  'name': 'Product 20',
                  'slug': 'prod-20',
                  'basePrice': '15.000',
                },
                'images': [],
              },
            },
          ],
        });

        testCartNotifier.updateCartState(cartWithNewProduct);
        await container.read(cartRecommendationsProvider.future);
        expect(mockRepo.cartRequestCount, equals(2)); // Exactly 1 new request!

        sub.close();
      },
    );

    test(
      '8. PR.3C.1 — Access token rotation does NOT trigger additional recommendation requests',
      () async {
        final mockRepo = MockProductRepository();
        final enabledStorefront = StorefrontModel.fromJson({
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store 1',
          'currency': 'KWD',
          'settings': {'showCartRecommendations': true},
        });

        final initialCart = CartModel.fromJson({
          'id': 'cart-1',
          'subtotal': '10.000',
          'total': '10.000',
          'itemCount': 1,
          'items': [
            {
              'id': 'item-1',
              'quantity': 1,
              'unitPrice': '10.000',
              'totalPrice': '10.000',
              'variant': {
                'id': 'var-1',
                'sku': 'SKU-1',
                'price': '10.000',
                'product': {
                  'id': 'prod-10',
                  'name': 'Product 10',
                  'slug': 'prod-10',
                  'basePrice': '10.000',
                },
                'images': [],
              },
            },
          ],
        });

        final storage = FakeCredentialStorage('token-v1', 'refresh-token');
        final coordinator = SessionCoordinator(storage);
        await coordinator.restoreSession();

        final testCartNotifier = TestCartNotifier(initialCart);
        final tokenNotifier = FakeAuthTokenNotifier('token-v1');

        final container = ProviderContainer(
          overrides: [
            sessionCoordinatorProvider.overrideWithValue(coordinator),
            authTokenProvider.overrideWith(() => tokenNotifier),
            storefrontProvider.overrideWith(
              (ref) => Future.value(enabledStorefront),
            ),
            productRepositoryProvider.overrideWithValue(mockRepo),
            cartProvider.overrideWith(() => testCartNotifier),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(cartRecommendationsProvider, (_, __) {});

        await container.read(cartProvider.future);
        await container.read(cartRecommendationsProvider.future);
        expect(mockRepo.cartRequestCount, equals(1)); // Initial load = 1 request

        // Simulate token rotation (e.g. background refresh updates access token string)
        (container.read(authTokenProvider.notifier) as FakeAuthTokenNotifier)
            .updateTokenForTest('token-v2-rotated');

        await container.read(cartRecommendationsProvider.future);
        expect(mockRepo.cartRequestCount, equals(1)); // 0 additional requests on token rotation!

        sub.close();
      },
    );
  });
}

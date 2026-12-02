import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/features/auth/models/auth_response_models.dart';
import 'package:ecommerce/features/auth/presentation/providers/user_provider.dart';
import 'package:ecommerce/features/cart/data/cart_repository.dart';
import 'package:ecommerce/features/cart/models/cart_model.dart';
import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce/features/favorites/presentation/providers/favorites_provider.dart';
import 'package:ecommerce/features/home/models/home_response_model.dart';
import 'package:ecommerce/features/home/presentation/widgets/product_card.dart';
import 'package:ecommerce/features/product/data/product_repository.dart';
import 'package:ecommerce/features/product/presentation/providers/similar_products_provider.dart';
import 'package:ecommerce/features/product/presentation/screens/product_details_screen.dart';
import 'package:ecommerce/features/storefront/models/storefront_model.dart';
import 'package:ecommerce/features/storefront/presentation/providers/storefront_provider.dart';
import 'package:ecommerce/main.dart';

class MockCartNotifier extends CartNotifier {
  int addItemCalls = 0;
  String? lastVariantId;
  int? lastQuantity;

  @override
  Future<void> addItem(String variantId, int quantity) async {
    addItemCalls++;
    lastVariantId = variantId;
    lastQuantity = quantity;
  }
}

class MockWishlistNotifier extends WishlistController {
  @override
  Future<WishlistStateData> build() async {
    return const WishlistStateData(
      wishlistId: 'wish-test',
      items: [],
      favoriteProductIds: {},
    );
  }
}

class FakeCurrentUser extends CurrentUser {
  @override
  Future<UserDto?> build() async => null;
}

class FakeAuthTokenNotifier extends AuthTokenNotifier {
  final String? initialToken;
  FakeAuthTokenNotifier([this.initialToken]);

  @override
  String? build() => initialToken;
}

class MockCartRepo implements CartRepository {
  @override
  Future<CartModel> getCart() async {
    return const CartModel.empty();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProductRepo implements ProductRepository {
  @override
  Future<ProductModel> getProductDetails(String id) async {
    return ProductModel.fromJson({
      'id': id,
      'name': 'Details Product',
      'slug': 'details-product',
      'price': {'basePrice': '10.000', 'finalPrice': '10.000'},
      'isInWishlist': false,
      'hasVariants': false,
    });
  }

  @override
  Future<ProductRecommendationsResultModel> getRecommendations(
    String productId, {
    int limit = 8,
    bool includeComplementary = true,
    int complementaryLimit = 6,
  }) async {
    return const ProductRecommendationsResultModel(
      similarEnabled: false,
      similarItems: [],
      complementaryEnabled: false,
      complementaryItems: [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    sharedPreferences = await SharedPreferences.getInstance();
  });

  group('Recommendation ProductCard Widget Tests', () {
    final fakeStorefront = StorefrontModel.fromJson({
      'id': 'tenant-test',
      'slug': 'tenant-test',
      'name': 'Test Tenant',
      'currency': 'KWD',
      'settings': {'showSimilarProducts': true, 'showComplementaryProducts': true},
    });

    testWidgets('1. Eligible recommendation card directly adds quantity 1 to cart', (tester) async {
      final mockCart = MockCartNotifier();
      final mockCartRepo = MockCartRepo();
      final mockRepo = MockProductRepo();
      final eligibleProduct = ProductModel.fromJson({
        'id': 'prod-eligible',
        'name': 'Eligible Product',
        'slug': 'eligible-prod',
        'price': {'basePrice': '10.000', 'finalPrice': '10.000'},
        'defaultVariantId': 'var-eligible',
        'canQuickAdd': true,
        'hasVariants': false,
        'isInWishlist': false,
      });

      bool addCallbackCalled = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authTokenProvider.overrideWith(() => FakeAuthTokenNotifier('valid-user-token')),
            currentUserProvider.overrideWith(() => FakeCurrentUser()),
            wishlistControllerProvider.overrideWith(() => MockWishlistNotifier()),
            cartRepositoryProvider.overrideWithValue(mockCartRepo),
            cartProvider.overrideWith(() => mockCart),
            storefrontProvider.overrideWith((ref) => Future.value(fakeStorefront)),
            productRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ProductCard(
                product: eligibleProduct,
                isRecommendationCard: true,
                onFavoriteTap: () {},
                onAddTap: () {
                  addCallbackCalled = true;
                },
              ),
            ),
          ),
        ),
      );

      final cartButton = find.byType(GestureDetector).last;
      await tester.tap(cartButton);
      await tester.pump();

      expect(mockCart.addItemCalls, equals(1));
      expect(mockCart.lastVariantId, equals('var-eligible'));
      expect(mockCart.lastQuantity, equals(1));
      expect(addCallbackCalled, isTrue);
    });

    testWidgets('2. Ineligible recommendation card (canQuickAdd: false) navigates to Product Details without calling Cart API', (tester) async {
      final mockCart = MockCartNotifier();
      final mockCartRepo = MockCartRepo();
      final mockRepo = MockProductRepo();
      final ineligibleProduct = ProductModel.fromJson({
        'id': 'prod-ineligible',
        'name': 'Ineligible Product',
        'slug': 'ineligible-prod',
        'price': {'basePrice': '15.000', 'finalPrice': '15.000'},
        'defaultVariantId': 'var-ineligible',
        'canQuickAdd': false,
        'hasVariants': true,
        'isInWishlist': false,
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authTokenProvider.overrideWith(() => FakeAuthTokenNotifier('valid-user-token')),
            currentUserProvider.overrideWith(() => FakeCurrentUser()),
            wishlistControllerProvider.overrideWith(() => MockWishlistNotifier()),
            cartRepositoryProvider.overrideWithValue(mockCartRepo),
            cartProvider.overrideWith(() => mockCart),
            storefrontProvider.overrideWith((ref) => Future.value(fakeStorefront)),
            productRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ProductCard(
                product: ineligibleProduct,
                isRecommendationCard: true,
                onFavoriteTap: () {},
                onAddTap: () {},
              ),
            ),
          ),
        ),
      );

      final cartButton = find.byType(GestureDetector).last;
      await tester.tap(cartButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(mockCart.addItemCalls, equals(0)); // Cart API NEVER called!
      expect(find.byType(ProductDetailsScreen), findsOneWidget); // Navigates to Product Details!
    });

    testWidgets('3. Ineligible guest recommendation card navigates without login dialog', (tester) async {
      final mockCartRepo = MockCartRepo();
      final mockRepo = MockProductRepo();
      final ineligibleProduct = ProductModel.fromJson({
        'id': 'prod-guest-ineligible',
        'name': 'Guest Ineligible Product',
        'slug': 'guest-ineligible-prod',
        'price': {'basePrice': '20.000', 'finalPrice': '20.000'},
        'defaultVariantId': null,
        'canQuickAdd': false,
        'hasVariants': true,
        'isInWishlist': false,
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authTokenProvider.overrideWith(() => FakeAuthTokenNotifier(null)), // Guest user
            currentUserProvider.overrideWith(() => FakeCurrentUser()),
            wishlistControllerProvider.overrideWith(() => MockWishlistNotifier()),
            cartRepositoryProvider.overrideWithValue(mockCartRepo),
            storefrontProvider.overrideWith((ref) => Future.value(fakeStorefront)),
            productRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ProductCard(
                product: ineligibleProduct,
                isRecommendationCard: true,
                onFavoriteTap: () {},
                onAddTap: () {},
              ),
            ),
          ),
        ),
      );

      final cardGesture = find.byType(GestureDetector).first;
      await tester.tap(cardGesture);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Login Required'), findsNothing); // No login gate for browsing!
      expect(find.byType(ProductDetailsScreen), findsOneWidget); // Opens details!
    });

    testWidgets('4. Eligible recommendation card clicked by guest shows Login Required dialog', (tester) async {
      final mockCartRepo = MockCartRepo();
      final mockRepo = MockProductRepo();
      final eligibleProduct = ProductModel.fromJson({
        'id': 'prod-guest-eligible',
        'name': 'Guest Eligible Product',
        'slug': 'guest-eligible-prod',
        'price': {'basePrice': '20.000', 'finalPrice': '20.000'},
        'defaultVariantId': 'var-guest-eligible',
        'canQuickAdd': true,
        'hasVariants': false,
        'isInWishlist': false,
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authTokenProvider.overrideWith(() => FakeAuthTokenNotifier(null)), // Guest user
            currentUserProvider.overrideWith(() => FakeCurrentUser()),
            wishlistControllerProvider.overrideWith(() => MockWishlistNotifier()),
            cartRepositoryProvider.overrideWithValue(mockCartRepo),
            storefrontProvider.overrideWith((ref) => Future.value(fakeStorefront)),
            productRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ProductCard(
                product: eligibleProduct,
                isRecommendationCard: true,
                onFavoriteTap: () {},
                onAddTap: () {},
              ),
            ),
          ),
        ),
      );

      final cartButton = find.byType(GestureDetector).last;
      await tester.tap(cartButton);
      await tester.pumpAndSettle();

      expect(find.text('Login Required'), findsOneWidget); // Shows Login Required dialog!
    });
  });
}

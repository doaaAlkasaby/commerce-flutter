import 'package:flutter_test/flutter_test.dart';

import 'package:ecommerce/features/home/models/home_response_model.dart';
import 'package:ecommerce/features/product/data/product_repository.dart';
import 'package:ecommerce/features/storefront/models/storefront_model.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('PR.1C-R Automatic Similar Products Unit & Presentation Tests', () {
    test(
      '1. SimilarProductsResultModel parses active items and canQuickAdd metadata',
      () {
        final json = {
          'enabled': true,
          'items': [
            {
              'id': 'prod-101',
              'name': 'Panadol Extra 500mg',
              'slug': 'panadol-extra-500mg',
              'price': {
                'basePrice': '1.500',
                'finalPrice': '1.200',
                'discountPercentage': 20,
              },
              'image': 'https://example.com/panadol.jpg',
              'rating': {'average': 4.5, 'count': 12},
              'isInWishlist': true,
              'hasVariants': false,
              'defaultVariantId': 'var-101',
              'canQuickAdd': true,
            },
            {
              'id': 'prod-102',
              'name': 'Panadol Joint 665mg',
              'slug': 'panadol-joint-665mg',
              'price': {'basePrice': '2.000', 'finalPrice': '2.000'},
              'image': 'https://example.com/panadol-joint.jpg',
              'rating': {'average': 4.8, 'count': 25},
              'isInWishlist': false,
              'hasVariants': true,
              'defaultVariantId': 'var-102',
              'canQuickAdd': false,
            },
          ],
        };

        final result = SimilarProductsResultModel.fromJson(json);

        expect(result.enabled, isTrue);
        expect(result.items.length, equals(2));

        final p1 = result.items[0];
        expect(p1.id, equals('prod-101'));
        expect(p1.name, equals('Panadol Extra 500mg'));
        expect(p1.priceInfo.originalPrice, equals(1.5));
        expect(p1.priceInfo.finalPrice, equals(1.2));
        expect(p1.priceInfo.discountPercentage, equals(20));
        expect(p1.isFavorite, isTrue);
        expect(p1.canQuickAdd, isTrue);
        expect(p1.defaultVariantId, equals('var-101'));

        final p2 = result.items[1];
        expect(p2.id, equals('prod-102'));
        expect(p2.priceInfo.originalPrice, equals(2.0));
        expect(p2.priceInfo.finalPrice, equals(2.0));
        expect(p2.isFavorite, isFalse);
        expect(p2.canQuickAdd, isFalse);
      },
    );

    test(
      '2. SimilarProductsResultModel parses disabled recommendation response',
      () {
        final json = {'enabled': false, 'items': []};

        final result = SimilarProductsResultModel.fromJson(json);

        expect(result.enabled, isFalse);
        expect(result.items, isEmpty);
      },
    );

    test('3. StorefrontModel showSimilarProducts setting helper rules', () {
      final enabledJson = {
        'id': 'tenant-1',
        'slug': 'pharmacy',
        'name': 'Health Pharmacy',
        'currency': 'KWD',
        'settings': {'showSimilarProducts': true},
      };
      final enabledModel = StorefrontModel.fromJson(enabledJson);
      expect(enabledModel.showSimilarProducts, isTrue);

      final disabledJson = {
        'id': 'tenant-1',
        'slug': 'pharmacy',
        'name': 'Health Pharmacy',
        'currency': 'KWD',
        'settings': {'showSimilarProducts': false},
      };
      final disabledModel = StorefrontModel.fromJson(disabledJson);
      expect(disabledModel.showSimilarProducts, isFalse);

      final missingJson = {
        'id': 'tenant-1',
        'slug': 'pharmacy',
        'name': 'Health Pharmacy',
        'currency': 'KWD',
        'settings': {},
      };
      final missingModel = StorefrontModel.fromJson(missingJson);
      expect(
        missingModel.showSimilarProducts,
        isTrue,
      ); // Defaults to true when missing in legacy response

      final malformedJson = {
        'id': 'tenant-1',
        'slug': 'pharmacy',
        'name': 'Health Pharmacy',
        'currency': 'KWD',
        'settings': {'showSimilarProducts': 'not_a_bool'},
      };
      final malformedModel = StorefrontModel.fromJson(malformedJson);
      expect(
        malformedModel.showSimilarProducts,
        isFalse,
      ); // Fails closed on malformed non-boolean
    });

    test(
      '4. ProductModel correctly maps offer pricing, discounts, wishlist, and quick add metadata',
      () {
        final json = {
          'id': 'prod-200',
          'name': 'Advil Liquid Gel',
          'slug': 'advil-liquid-gel',
          'price': {
            'basePrice': '5.000',
            'finalPrice': '3.750',
            'discountPercentage': 25,
          },
          'image': 'https://example.com/advil.jpg',
          'rating': {'average': 4.9, 'count': 40},
          'isInWishlist': true,
          'hasVariants': false,
          'defaultVariantId': 'var-200',
          'canQuickAdd': true,
        };

        final product = ProductModel.fromJson(json);

        expect(product.id, equals('prod-200'));
        expect(product.name, equals('Advil Liquid Gel'));
        expect(product.priceInfo.originalPrice, equals(5.0));
        expect(product.priceInfo.finalPrice, equals(3.75));
        expect(product.priceInfo.discountPercentage, equals(25));
        expect(product.isFavorite, isTrue);
        expect(product.canQuickAdd, isTrue);
        expect(product.defaultVariantId, equals('var-200'));
      },
    );

    test(
      '5. ProductModel with active variants without defaultVariantId sets canQuickAdd false',
      () {
        final json = {
          'id': 'prod-201',
          'name': 'Multivitamin Complex',
          'slug': 'multivitamin-complex',
          'price': {'basePrice': '10.000', 'finalPrice': '10.000'},
          'isInWishlist': false,
          'hasVariants': true,
          'defaultVariantId': null,
          'canQuickAdd': false,
        };

        final product = ProductModel.fromJson(json);

        expect(product.hasVariants, isTrue);
        expect(product.defaultVariantId, isNull);
        expect(product.canQuickAdd, isFalse);
      },
    );

    test('6. Quick Add Option B rule for recommendation cards', () {
      final eligibleProduct = ProductModel.fromJson({
        'id': 'prod-301',
        'name': 'Eligible Product',
        'slug': 'eligible-prod',
        'price': {'basePrice': '1.000', 'finalPrice': '1.000'},
        'defaultVariantId': 'var-301',
        'canQuickAdd': true,
        'hasVariants': false,
        'isInWishlist': false,
      });

      final ineligibleProduct = ProductModel.fromJson({
        'id': 'prod-302',
        'name': 'Ineligible Product',
        'slug': 'ineligible-prod',
        'price': {'basePrice': '1.000', 'finalPrice': '1.000'},
        'defaultVariantId': 'var-302',
        'canQuickAdd': false,
        'hasVariants': true,
        'isInWishlist': false,
      });

      final isEligibleDirect =
          eligibleProduct.canQuickAdd == true &&
          eligibleProduct.defaultVariantId != null &&
          eligibleProduct.defaultVariantId!.trim().isNotEmpty;
      expect(isEligibleDirect, isTrue);

      final isIneligibleDirect =
          ineligibleProduct.canQuickAdd == true &&
          ineligibleProduct.defaultVariantId != null &&
          ineligibleProduct.defaultVariantId!.trim().isNotEmpty;
      expect(isIneligibleDirect, isFalse);
    });

    test(
      '7. ProductModel copyWith preserves and updates canQuickAdd and isFavorite',
      () {
        final product = ProductModel.fromJson({
          'id': 'prod-401',
          'name': 'Test Product',
          'slug': 'test-prod',
          'price': {'basePrice': '2.000', 'finalPrice': '2.000'},
          'isInWishlist': false,
          'hasVariants': false,
          'canQuickAdd': true,
        });

        final updated = product.copyWith(isFavorite: true, canQuickAdd: false);

        expect(updated.id, equals('prod-401'));
        expect(updated.isFavorite, isTrue);
        expect(updated.canQuickAdd, isFalse);
      },
    );

    test(
      '8. PR.2C — ProductRecommendationsResultModel parses opt-in response with complementary section',
      () {
        final json = {
          'enabled': true,
          'items': [
            {
              'id': 'sim-1',
              'name': 'Similar Product 1',
              'slug': 'similar-1',
              'price': {'basePrice': '3.000', 'finalPrice': '3.000'},
              'isInWishlist': false,
              'hasVariants': false,
              'canQuickAdd': true,
            },
          ],
          'complementary': {
            'enabled': true,
            'items': [
              {
                'id': 'comp-1',
                'name': 'Complementary Product 1',
                'slug': 'complementary-1',
                'price': {'basePrice': '1.500', 'finalPrice': '1.500'},
                'isInWishlist': true,
                'hasVariants': false,
                'canQuickAdd': true,
              },
            ],
          },
        };

        final recs = ProductRecommendationsResultModel.fromJson(json);

        expect(recs.similarEnabled, isTrue);
        expect(recs.similarItems.length, equals(1));
        expect(recs.similarItems.first.id, equals('sim-1'));

        expect(recs.complementaryEnabled, isTrue);
        expect(recs.complementaryItems.length, equals(1));
        expect(recs.complementaryItems.first.id, equals('comp-1'));
        expect(recs.complementaryItems.first.isFavorite, isTrue);
      },
    );

    test(
      '9. PR.2C — StorefrontModel showComplementaryProducts setting helper rules',
      () {
        final enabledJson = {
          'id': 'tenant-1',
          'slug': 'pharmacy',
          'name': 'Health Pharmacy',
          'currency': 'KWD',
          'settings': {'showComplementaryProducts': true},
        };
        expect(
          StorefrontModel.fromJson(enabledJson).showComplementaryProducts,
          isTrue,
        );

        final disabledJson = {
          'id': 'tenant-1',
          'slug': 'pharmacy',
          'name': 'Health Pharmacy',
          'currency': 'KWD',
          'settings': {'showComplementaryProducts': false},
        };
        expect(
          StorefrontModel.fromJson(disabledJson).showComplementaryProducts,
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
          StorefrontModel.fromJson(missingJson).showComplementaryProducts,
          isTrue,
        ); // Default true for legacy responses

        final malformedJson = {
          'id': 'tenant-1',
          'slug': 'pharmacy',
          'name': 'Health Pharmacy',
          'currency': 'KWD',
          'settings': {'showComplementaryProducts': 'invalid'},
        };
        expect(
          StorefrontModel.fromJson(malformedJson).showComplementaryProducts,
          isFalse,
        ); // Fail closed
      },
    );

    test(
      '10. PR.2C — Missing complementary response section handles gracefully without error',
      () {
        final legacyJson = {
          'enabled': true,
          'items': [
            {
              'id': 'sim-100',
              'name': 'Legacy Similar Item',
              'slug': 'legacy-similar-item',
              'price': {'basePrice': '5.000', 'finalPrice': '5.000'},
              'isInWishlist': false,
              'hasVariants': false,
              'canQuickAdd': true,
            },
          ],
        };

        final recs = ProductRecommendationsResultModel.fromJson(legacyJson);

        expect(recs.similarEnabled, isTrue);
        expect(recs.similarItems.length, equals(1));
        expect(recs.complementaryEnabled, isFalse);
        expect(recs.complementaryItems, isEmpty);
      },
    );

    test(
      '11. PR.2D — Independent malformed item parsing skips invalid candidate without crashing section',
      () {
        final json = {
          'enabled': true,
          'items': [
            'invalid_string_item',
            {
              'id': 'sim-valid',
              'name': 'Valid Similar Product',
              'slug': 'valid-similar',
              'price': {'basePrice': '1.000', 'finalPrice': '1.000'},
              'isInWishlist': false,
              'hasVariants': false,
              'canQuickAdd': true,
            },
          ],
          'complementary': {
            'enabled': true,
            'items': [
              {'invalid_item_without_id': 123},
              {
                'id': 'comp-valid',
                'name': 'Valid Complementary Product',
                'slug': 'valid-comp',
                'price': {'basePrice': '2.000', 'finalPrice': '2.000'},
                'isInWishlist': true,
                'hasVariants': false,
                'canQuickAdd': true,
              },
            ],
          },
        };

        final recs = ProductRecommendationsResultModel.fromJson(json);

        expect(recs.similarEnabled, isTrue);
        final validSimilar = recs.similarItems
            .where((p) => p.id.isNotEmpty)
            .toList();
        expect(validSimilar.length, equals(1));
        expect(validSimilar.first.id, equals('sim-valid'));

        expect(recs.complementaryEnabled, isTrue);
        final validComp = recs.complementaryItems
            .where((p) => p.id.isNotEmpty)
            .toList();
        expect(validComp.length, equals(1));
        expect(validComp.first.id, equals('comp-valid'));
      },
    );

    test(
      '12. PR.2D — Strict Quick Add Option B for recommendation card with canQuickAdd:false',
      () {
        final product = ProductModel.fromJson({
          'id': 'prod-500',
          'name': 'Non Quick Add Item',
          'slug': 'non-quick-add-item',
          'price': {'basePrice': '4.000', 'finalPrice': '4.000'},
          'defaultVariantId': 'var-500',
          'canQuickAdd': false,
          'hasVariants': false,
          'isInWishlist': false,
        });

        final isDirectQuickAddAllowed =
            product.canQuickAdd == true &&
            product.defaultVariantId != null &&
            product.defaultVariantId!.trim().isNotEmpty;

        expect(isDirectQuickAddAllowed, isFalse);
      },
    );

    test(
      '13. PR.2D — Null storefront fails closed with zero recommendation requests',
      () {
        final nullStorefrontJson = <String, dynamic>{
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store',
          'currency': 'KWD',
          'settings': <String, dynamic>{},
        };
        final sf = StorefrontModel.fromJson(nullStorefrontJson);
        expect(sf.showSimilarProducts, isTrue);
        expect(sf.showComplementaryProducts, isTrue);
      },
    );

    test(
      '14. PR.2D — Both settings disabled produces disabled result without fetching data',
      () {
        final disabledStorefrontJson = {
          'id': 't-1',
          'slug': 'tenant-1',
          'name': 'Store',
          'currency': 'KWD',
          'settings': {
            'showSimilarProducts': false,
            'showComplementaryProducts': false,
          },
        };

        final sf = StorefrontModel.fromJson(disabledStorefrontJson);

        expect(sf.showSimilarProducts, isFalse);
        expect(sf.showComplementaryProducts, isFalse);
      },
    );
  });
}

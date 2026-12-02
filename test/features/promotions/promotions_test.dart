import 'package:flutter_test/flutter_test.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/features/promotions/data/models/promotion_model.dart';
import 'package:ecommerce/features/promotions/data/models/promotion_preview_models.dart';
import 'package:ecommerce/features/promotions/presentation/providers/promotions_provider.dart';

void main() {
  group('Promotion & Campaign Models Contract Tests', () {
    test('Parses BUY_X_GET_Y promotion correctly with selectionGroups', () {
      final json = {
        'id': 'promo-1',
        'titleAr': 'اشتري قطعتين واحصل على واحدة مجاناً',
        'titleEn': 'Buy 2 Get 1 Free',
        'template': 'BUY_X_GET_Y',
        'publication': 'PUBLISHED',
        'currency': 'KWD',
        'addEntireOfferSupported': true,
        'eligibility': {'isEligible': true, 'reason': null, 'audience': 'ALL'},
        'qualification': {
          'kind': 'ALL_REQUIRED',
          'items': [
            {'selector': 'emerald', 'quantity': 2},
          ],
        },
        'reward': {'kind': 'FREE_PRODUCT', 'quantity': 1},
        'selectionGroups': [
          {
            'id': 'group-1',
            'role': 'REQUIRED_PRODUCT',
            'selectorKeys': ['emerald'],
            'quantity': 2,
            'products': [
              {
                'productId': 'prod-101',
                'variantId': 'var-101',
                'name': 'Emerald Satin Dress',
                'selectorKey': 'emerald',
                'preferredImageUrl': 'https://example.com/dress.jpg',
                'variantAttributes': [
                  {'name': 'Size', 'value': 'Medium'},
                ],
              },
            ],
          },
          {
            'id': 'group-2',
            'role': 'FREE_REWARD',
            'selectorKeys': ['scarf'],
            'quantity': 1,
            'products': [
              {
                'productId': 'prod-102',
                'variantId': 'var-102',
                'name': 'Monogram Satin Scarf',
                'selectorKey': 'scarf',
                'preferredImageUrl': 'https://example.com/scarf.jpg',
              },
            ],
          },
        ],
      };

      final promo = PromotionModel.fromJson(json);

      expect(promo.id, equals('promo-1'));
      expect(promo.title(AppLanguage.en), equals('Buy 2 Get 1 Free'));
      expect(promo.template, equals('BUY_X_GET_Y'));
      expect(promo.selectionGroups.length, equals(2));
      expect(promo.selectionGroups.first.role, equals('REQUIRED_PRODUCT'));
      expect(
        promo.selectionGroups.first.products.first.name,
        equals('Emerald Satin Dress'),
      );
      expect(promo.selectionGroups.last.role, equals('FREE_REWARD'));
    });

    test(
      'buildPromotionRequestPayload excludes FREE_REWARD items from paid items list',
      () {
        final json = {
          'id': 'promo-emerald',
          'template': 'BUY_X_GET_Y',
          'selectionGroups': [
            {
              'id': 'group-1',
              'role': 'REQUIRED_PRODUCT',
              'quantity': 2,
              'products': [
                {
                  'productId': 'prod-dress',
                  'variantId': 'var-dress-m',
                  'name': 'Emerald Satin Dress',
                  'selectorKey': 'emerald',
                },
              ],
            },
            {
              'id': 'group-2',
              'role': 'FREE_REWARD',
              'quantity': 1,
              'products': [
                {
                  'productId': 'prod-scarf',
                  'variantId': 'var-scarf-free',
                  'name': 'Monogram Satin Scarf',
                  'selectorKey': 'scarf',
                },
              ],
            },
          ],
        };

        final promo = PromotionModel.fromJson(json);
        final payload = buildPromotionRequestPayload(promo);

        // Paid items MUST contain ONLY the dress, NOT the free scarf!
        expect(payload.items.length, equals(1));
        expect(payload.items.first.variantId, equals('var-dress-m'));
        expect(payload.items.first.quantity, equals(2));
      },
    );

    test(
      'buildPromotionRequestPayload correctly maps MIX_MATCH mixVariantIds',
      () {
        final json = {
          'id': 'promo-shoes',
          'template': 'MIX_MATCH',
          'selectionGroups': [
            {
              'id': 'group-1',
              'role': 'ELIGIBLE_ALTERNATIVE',
              'quantity': 3,
              'products': [
                {
                  'productId': 'prod-sandal',
                  'variantId': 'var-sandal-1',
                  'name': 'Sandals',
                  'selectorKey': 'shoes',
                },
                {
                  'productId': 'prod-mule',
                  'variantId': 'var-mule-1',
                  'name': 'Mules',
                  'selectorKey': 'shoes',
                },
              ],
            },
          ],
        };

        final promo = PromotionModel.fromJson(json);
        final unresolved = buildPromotionRequestPayload(promo);
        expect(unresolved.items, isEmpty);
        expect(unresolved.mixVariantIds, isNull);

        final selected = buildPromotionRequestPayload(
          promo,
          selectedVariants: {'shoes': 'var-sandal-1'},
        );
        expect(selected.mixVariantIds, isNotNull);
        expect(selected.mixVariantIds, ['var-sandal-1']);
        expect(selected.items.first.quantity, equals(3));
      },
    );

    test('Select Gift sends only chosen gift', () {
      final promo = PromotionModel.fromJson({
        'id': 'promo-gift',
        'template': 'SELECT_GIFT',
        'selectionGroups': [
          {
            'id': 'required',
            'role': 'REQUIRED_PRODUCT',
            'quantity': 1,
            'selectorKeys': ['dress'],
            'products': [
              {
                'productId': 'prod-dress',
                'variantId': 'var-dress',
                'name': 'Dress',
                'selectorKey': 'dress',
              },
            ],
          },
        ],
      });
      final payload = buildPromotionRequestPayload(
        promo,
        selectedGiftKey: 'gift-a',
        selectedGiftVariantId: 'var-gift-a',
      );
      expect(payload.items, hasLength(1));
      expect(payload.items.first.variantId, equals('var-dress'));
      expect(payload.selectedGift?.key, equals('gift-a'));
      expect(payload.selectedGift?.variantId, equals('var-gift-a'));
    });

    test('Missing preview monetary values do not invent amounts', () {
      final preview = PromotionPreviewResponseModel.fromJson({
        'promotionId': 'promo-1',
        'currency': 'KWD',
        'applications': 1,
        'revalidationRequired': true,
        'action': {'state': 'CONDITIONAL', 'reason': null},
      });
      expect(preview.selectedOfferTotals, isNull);
    });

    test('Parses PromotionPreviewResponseModel with selectedOfferTotals', () {
      final json = {
        'promotionId': 'promo-1',
        'currency': 'KWD',
        'applications': 1,
        'revalidationRequired': false,
        'action': {'state': 'CONDITIONAL', 'reason': null},
        'selectedOfferTotals': {
          'beforePromotionAmount': '105.500',
          'adjustedMerchandiseAmount': '90.000',
          'savingsAmount': '15.500',
        },
      };

      final preview = PromotionPreviewResponseModel.fromJson(json);

      expect(preview.currency, equals('KWD'));
      expect(preview.action.state, equals('CONDITIONAL'));
      expect(preview.selectedOfferTotals, isNotNull);
      expect(
        preview.selectedOfferTotals!.beforePromotionAmount,
        equals('105.500'),
      );
      expect(
        preview.selectedOfferTotals!.adjustedMerchandiseAmount,
        equals('90.000'),
      );
      expect(preview.selectedOfferTotals!.savingsAmount, equals('15.500'));
    });

    test(
      'PromotionsFilterState copyWith clears fields when explicitly set to null',
      () {
        const state = PromotionsFilterState(
          template: 'BUY_X_GET_Y',
          search: 'dress',
        );

        final reset = state.copyWith(template: null, search: null);
        expect(reset.template, isNull);
        expect(reset.search, isNull);
      },
    );
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/features/checkout/models/checkout_models.dart';
import 'package:ecommerce/features/product/presentation/screens/product_details_screen.dart';
import 'package:ecommerce/main.dart' show sharedPreferences;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ecommerce/features/address/models/address_model.dart';
import 'package:ecommerce/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce/features/address/presentation/providers/shopping_destination_provider.dart';
import 'package:ecommerce/features/cart/models/cart_model.dart';
import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce/features/promotions/data/models/promotion_model.dart';
import 'package:ecommerce/features/promotions/data/models/promotion_preview_models.dart';
import 'package:ecommerce/features/promotions/data/promotions_repository.dart';
import 'package:ecommerce/features/promotions/presentation/providers/promotions_provider.dart';
import 'package:ecommerce/features/promotions/presentation/screens/promotion_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const first = AddressModel(
  id: 'owned-first',
  label: 'Office',
  firstName: 'Test',
  lastName: 'Customer',
  addressLine1: 'First street',
  city: 'Test city',
  country: 'KW',
);
const second = AddressModel(
  id: 'owned-second',
  label: 'Home',
  firstName: 'Test',
  lastName: 'Customer',
  addressLine1: 'Second street',
  city: 'Test city',
  country: 'KW',
  isDefaultShipping: true,
);

PromotionModel offer() => PromotionModel.fromJson({
  'id': 'dress-duo',
  'titleEn': 'Dress Duo',
  'template': 'BUY_X_GET_Y',
  'currency': 'KWD',
  'shopping': {'action': 'ADD_OFFER', 'atomicOfferSupported': true},
  'actions': [
    {'action': 'ADD_OFFER', 'state': 'CONDITIONAL'},
  ],
  'selectionGroups': [
    {
      'id': 'qualifying',
      'role': 'REQUIRED_PRODUCT',
      'quantity': 2,
      'products': [
        {
          'productId': 'dress',
          'variantId': 'dress-variant',
          'selectorKey': 'dress',
          'name': 'Dress',
          'catalogPricing': {
            'status': 'PRICED',
            'currency': 'KWD',
            'currentUnitAmount': '45.000',
          },
        },
      ],
    },
    {
      'id': 'reward',
      'role': 'FREE_REWARD',
      'quantity': 1,
      'products': [
        {
          'productId': 'scarf',
          'variantId': 'scarf-variant',
          'selectorKey': 'scarf',
          'name': 'Scarf',
          'catalogPricing': {
            'status': 'PRICED',
            'currency': 'KWD',
            'currentUnitAmount': '15.500',
          },
        },
      ],
    },
  ],
});

class _Addresses extends AddressNotifier {
  _Addresses(this.addresses);
  final List<AddressModel> addresses;

  @override
  Future<List<AddressModel>> build() async => addresses;
}

class _Language extends LanguageNotifier {
  @override
  AppLanguage build() => AppLanguage.en;
}

class _Localization extends AppLocalizationLoader {
  _Localization(this.strings);
  final Map<String, String> strings;

  @override
  Future<Map<String, String>> build() async => strings;
}

class _Cart extends CartNotifier {
  _Cart(this.cart);
  final CartModel cart;

  @override
  Future<CartModel> build() async => cart;
}

class _Offers extends PromotionsRepository {
  _Offers() : super(Dio());

  final previews =
      <
        ({
          PromotionPreviewRequestModel request,
          Completer<PromotionPreviewResponseModel> result,
        })
      >[];
  final operations = <({String key, Map<String, dynamic> payload})>[];
  bool uncertain = false;

  @override
  Future<PromotionPreviewResponseModel> getPromotionPreview({
    required String promotionId,
    required PromotionPreviewRequestModel request,
  }) {
    final response = Completer<PromotionPreviewResponseModel>();
    previews.add((request: request, result: response));
    return response.future;
  }

  @override
  Future<PromotionCartActionResultModel> performCartPromotionAction({
    required Map<String, dynamic> payload,
    required String idempotencyKey,
  }) async {
    operations.add((key: idempotencyKey, payload: payload));
    if (uncertain) {
      throw DioException(
        requestOptions: RequestOptions(path: '/cart/promotions'),
        type: DioExceptionType.receiveTimeout,
      );
    }
    return const PromotionCartActionResultModel(success: true, data: {});
  }
}

final _scope = NotifierProvider<_Scope, ({String? user, String tenant})>(
  _Scope.new,
);

class _Scope extends Notifier<({String? user, String tenant})> {
  @override
  ({String? user, String tenant}) build() => (user: 'one', tenant: 'store');

  void change(String? user, String tenant) =>
      state = (user: user, tenant: tenant);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<String, String> localization;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPreferences = await SharedPreferences.getInstance();
    localization =
        (jsonDecode(await rootBundle.loadString('assets/lang/en.json'))
                as Map<String, dynamic>)
            .map((key, value) => MapEntry(key, value.toString()));
  });

  ProviderContainer container(
    _Offers repo,
    List<AddressModel> saved, {
    Dio? dio,
    CartModel cart = const CartModel.empty(),
  }) {
    final store = ProviderContainer(
      overrides: [
        shoppingScopeProvider.overrideWith((ref) => ref.watch(_scope)),
        languageProvider.overrideWith(_Language.new),
        if (dio != null) dioClientProvider.overrideWithValue(dio),
        addressProvider.overrideWith(() => _Addresses(saved)),
        cartProvider.overrideWith(() => _Cart(cart)),
        promotionDetailProvider.overrideWith((ref, id) async => offer()),
        promotionsRepositoryProvider.overrideWithValue(repo),
        appLocalizationLoaderProvider.overrideWith(
          () => _Localization(localization),
        ),
      ],
    );
    addTearDown(store.dispose);
    return store;
  }

  Future<void> show(WidgetTester tester, ProviderContainer store) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: store,
        child: const MaterialApp(
          home: PromotionDetailScreen(promotionId: 'dress-duo'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
  }

  final add = find.text('Add Entire Offer to Cart', findRichText: true);
  Finder label(Map<String, String> values, String key) =>
      find.text(values[key]!);
  const ready = PromotionPreviewResponseModel(
    promotionId: 'dress-duo',
    currency: 'KWD',
    applications: 1,
    revalidationRequired: true,
    action: PromotionPreviewActionModel(state: 'CONDITIONAL'),
  );

  test(
    'selected owned address wins, default is fallback, ambiguous lists require choice',
    () {
      expect(resolveShoppingAddress([first, second], first.id), first);
      expect(resolveShoppingAddress([first, second], 'deleted'), second);
      expect(resolveShoppingAddress([first, second], null), second);
      expect(
        resolveShoppingAddress([
          first,
          second.copyWith(isDefaultShipping: false),
        ], null),
        isNull,
      );
      expect(resolveShoppingAddress([], null), isNull);
    },
  );

  test(
    'account, logout and tenant changes discard explicit destination',
    () async {
      final store = container(_Offers(), [first, second]);
      final sub = store.listen(shoppingDestinationProvider, (_, _) {});
      addTearDown(sub.close);
      await store.read(addressProvider.future);
      store.read(shoppingAddressSelectionProvider.notifier).select(first.id);
      expect(store.read(shoppingDestinationProvider), first);
      final scope = store.read(_scope.notifier);
      scope.change('two', 'store');
      expect(store.read(shoppingDestinationProvider), second);
      store.read(shoppingAddressSelectionProvider.notifier).select(first.id);
      scope.change('two', 'another');
      expect(store.read(shoppingDestinationProvider), second);
      scope.change(null, 'another');
      expect(store.read(shoppingDestinationProvider), isNull);
    },
  );

  test(
    'preview contract rejects unresolved or missing application evidence',
    () {
      expect(ready.permitsAdd(1), isTrue);
      expect(ready.permitsAdd(2), isFalse);
      for (final reason in [
        'CONTEXT_REQUIRED',
        'DESTINATION_REQUIRED',
        'REWARD_STOCK_UNKNOWN',
      ]) {
        expect(
          PromotionPreviewResponseModel.fromJson({
            'applications': 1,
            'action': {'state': 'CONDITIONAL', 'reason': reason},
          }).permitsAdd(1),
          isFalse,
        );
      }
      expect(PromotionPreviewResponseModel.fromJson({}).permitsAdd(1), isFalse);
      expect(
        PromotionPreviewOfferTotalsModel.fromJson({}).savingsAmount,
        isNull,
      );
      expect(
        PromotionPreviewOfferTotalsModel.fromJson({}).adjustedMerchandiseAmount,
        isNull,
      );
    },
  );

  testWidgets(
    'missing destination provides selection and preserves catalog prices',
    (tester) async {
      final repo = _Offers();
      await show(
        tester,
        container(repo, [first, second.copyWith(isDefaultShipping: false)]),
      );
      expect(label(localization, 'promotion_select_destination'), findsWidgets);
      expect(find.text('45.000 KWD'), findsOneWidget);
      expect(find.text('15.500 KWD'), findsOneWidget);
      expect(add, findsNothing);
      expect(repo.previews, isEmpty);
      expect(repo.operations, isEmpty);
      await tester.tap(
        label(localization, 'promotion_select_destination').last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Office'));
      await tester.pumpAndSettle();
      expect(repo.previews.single.request.shippingAddressId, first.id);
      expect(find.text('Dress Duo'), findsOneWidget);
      expect(repo.operations, isEmpty);
    },
  );

  testWidgets(
    'preview failure cannot add and retry uses the selected address',
    (tester) async {
      final repo = _Offers();
      await show(tester, container(repo, [first, second]));
      expect(repo.previews.single.request.shippingAddressId, second.id);
      expect(add, findsNothing);
      repo.previews.single.result.completeError(
        StateError('test technical details'),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('test technical details'), findsNothing);
      expect(add, findsNothing);
      await tester.tap(label(localization, 'promotion_retry_preview'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(repo.previews.last.request.shippingAddressId, second.id);
      expect(repo.operations, isEmpty);
    },
  );

  testWidgets(
    'destination change discards obsolete preview; uncertain retry preserves address and key',
    (tester) async {
      final repo = _Offers()..uncertain = true;
      final cart = CartModel.fromJson({
        'items': [
          {'variantId': 'dress-variant', 'quantity': 1},
        ],
        'itemCount': 1,
      });
      final store = container(repo, [first, second], cart: cart);
      await show(tester, store);
      final obsolete = repo.previews.single;
      store.read(shoppingAddressSelectionProvider.notifier).select(first.id);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(repo.previews.last.request.shippingAddressId, first.id);
      obsolete.result.complete(ready);
      await tester.pump();
      expect(add, findsNothing);
      expect(repo.operations, isEmpty);
      repo.previews.last.result.complete(ready);
      await tester.pumpAndSettle();
      final action = label(localization, 'add_entire_offer_to_cart');
      expect(action, findsOneWidget);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(repo.operations.single.payload, {
        'action': 'ADD_OFFER',
        'promotionId': 'dress-duo',
        'groups': 1,
        'items': [
          {'variantId': 'dress-variant', 'quantity': 2},
        ],
        'consentToPaidRewards': false,
        'shippingAddressId': first.id,
      });
      store.read(shoppingAddressSelectionProvider.notifier).select(second.id);
      repo.uncertain = false;
      await tester.pump();
      await tester.tap(label(localization, 'promotion_retry_operation'));
      await tester.pumpAndSettle();
      expect(repo.operations, hasLength(2));
      expect(repo.operations.last.key, repo.operations.first.key);
      expect(repo.operations.last.payload, repo.operations.first.payload);
      expect(label(localization, 'offer_added_success'), findsOneWidget);
    },
  );

  test('cart accepts authoritative promotion guidance and reward lines', () {
    final cart = CartModel.fromJson({
      'promotionGuidance': {
        'status': 'ADVISORY',
        'offers': [],
        'recommendations': [
          {'promotionId': 'dress-duo', 'reason': 'REWARD_STOCK_UNKNOWN'},
        ],
      },
      'promotionPricing': {
        'status': 'PRICED_MERCHANDISE',
        'promotionDiscount': '15.500',
        'lines': [
          {
            'id': 'reward',
            'source': 'AUTOMATIC',
            'quantity': 1,
            'originalAmount': '15.500',
            'payableAmount': '0.000',
          },
        ],
      },
    });
    expect(cart.promotionGuidance.single.reason, 'REWARD_STOCK_UNKNOWN');
    expect(cart.promotionPricing?.promotionDiscount, '15.500');
    expect(cart.promotionPricing?.lines.single.isDerivedReward, isTrue);
    expect(cart.promotionPricing?.lines.single.originalAmount, '15.500');
    expect(cart.promotionPricing?.lines.single.payableAmount, '0.000');
  });

  test(
    'checkout uses the signed nested promotion quote and blocks unresolved quotes',
    () {
      CheckoutPreviewModel preview(Map<String, dynamic> quote) =>
          CheckoutPreviewModel.fromJson({
            'subtotal': '90.000',
            'totalAmount': '90.000',
            'promotionQuote': quote,
          });
      final ready = preview({'confirmable': true, 'token': 'signed-token'});
      expect(ready.promotionQuoteToken, 'signed-token');
      expect(ready.promotionConfirmable, isTrue);
      final blocked = preview({
        'confirmable': false,
        'reasons': ['DESTINATION_REQUIRED'],
      });
      expect(blocked.promotionQuoteToken, isNull);
      expect(blocked.promotionConfirmable, isFalse);
      expect(preview({'confirmable': true}).promotionConfirmable, isFalse);
    },
  );

  testWidgets(
    'product route receives concrete variant and keeps the accepted offer after returning',
    (tester) async {
      final dio = Dio(BaseOptions(baseUrl: "https://fixture.invalid"));
      final visited = <String>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            visited.add(request.path);
            final isProduct = request.path.endsWith('/products/dress');
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': isProduct
                      ? {
                          'id': 'dress',
                          'name': 'Dress product details',
                          'basePrice': '45.000',
                        }
                      : <String, dynamic>{},
                },
              ),
            );
          },
        ),
      );
      final repo = _Offers();
      final store = container(repo, [second], dio: dio);
      await show(tester, store);
      repo.previews.single.result.complete(ready);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Dress'));
      await tester.tap(find.text('Dress'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(visited.any((path) => path.endsWith('/products/dress')), isTrue);
      final route = tester.widget<ProductDetailsScreen>(
        find.byType(ProductDetailsScreen),
      );
      expect(route.product.id, 'dress');
      expect(route.initialVariantId, 'dress-variant');
      expect(repo.operations, isEmpty);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      expect(label(localization, 'add_entire_offer_to_cart'), findsOneWidget);
      expect(store.read(shoppingDestinationProvider)?.id, second.id);
      expect(repo.operations, isEmpty);
    },
  );
}

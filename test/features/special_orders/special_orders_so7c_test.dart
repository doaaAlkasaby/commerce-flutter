import 'package:flutter_test/flutter_test.dart';

import 'package:ecommerce/features/special_orders/models/special_order_quotation_model.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('SO.7C Special Orders Quotation Models & Integration Tests', () {
    test(
      '1. SpecialOrderQuotationModel parses published quotation JSON correctly',
      () {
        final json = {
          'id': 'quote-101',
          'requestId': 'req-101',
          'tenantId': 'tenant-a',
          'version': 1,
          'status': 'PUBLISHED',
          'currency': 'KWD',
          'taxCountryCode': 'KW',
          'sourcingDays': 3,
          'validityHours': 48,
          'notes': 'Products available for delivery',
          'sourcingFee': '2.500',
          'sourcingFeeDescription': 'Special Sourcing Fee',
          'sourcingFeeTax': '0.000',
          'createdAt': '2026-11-26T10:00:00Z',
          'publishedAt': '2026-11-26T10:00:00Z',
          'expiresAt': '2028-11-28T10:00:00Z',
          'availableProducts': [
            {
              'id': 'qitem-1',
              'type': 'AVAILABLE',
              'name': 'Panadol Extra 500mg',
              'specifications': 'Pack of 24',
              'offeredQuantity': 5,
              'unitPrice': '1.500',
              'pricesIncludeTax': true,
              'hasImage': true,
            },
          ],
          'suggestedProducts': [
            {
              'id': 'qitem-2',
              'type': 'SUGGESTED',
              'name': 'Panadol Joint 665mg',
              'specifications': 'Pack of 18',
              'offeredQuantity': 3,
              'unitPrice': '2.000',
              'pricesIncludeTax': true,
              'hasImage': false,
            },
          ],
        };

        final quotation = SpecialOrderQuotationModel.fromJson(json);

        expect(quotation.id, equals('quote-101'));
        expect(quotation.requestId, equals('req-101'));
        expect(quotation.version, equals(1));
        expect(quotation.status, equals('PUBLISHED'));
        expect(quotation.isPublished, isTrue);
        expect(quotation.isExpired, isFalse);
        expect(quotation.isAccepted, isFalse);
        expect(quotation.currency, equals('KWD'));
        expect(quotation.sourcingDays, equals(3));
        expect(quotation.sourcingFee, equals('2.500'));
        expect(quotation.availableProducts.length, equals(1));
        expect(quotation.suggestedProducts.length, equals(1));

        final available = quotation.availableProducts.first;
        expect(available.id, equals('qitem-1'));
        expect(available.isAvailable, isTrue);
        expect(available.offeredQuantity, equals(5));
        expect(available.unitPrice, equals('1.500'));

        final suggested = quotation.suggestedProducts.first;
        expect(suggested.id, equals('qitem-2'));
        expect(suggested.isSuggested, isTrue);
        expect(suggested.offeredQuantity, equals(3));
        expect(suggested.unitPrice, equals('2.000'));
      },
    );

    test(
      '2. QuotationCalculationResultModel parses server-calculated breakdown correctly',
      () {
        final json = {
          'quotationId': 'quote-101',
          'version': 1,
          'currency': 'KWD',
          'subtotal': '7.500',
          'taxAmount': '0.000',
          'sourcingFee': '2.500',
          'sourcingFeeTax': '0.000',
          'totalAmount': '10.000',
          'items': [
            {
              'itemId': 'qitem-1',
              'quantity': 5,
              'unitPrice': '1.500',
              'lineSubtotal': '7.500',
              'lineTax': '0.000',
              'lineTotal': '7.500',
            },
          ],
        };

        final calc = QuotationCalculationResultModel.fromJson(json);

        expect(calc.quotationId, equals('quote-101'));
        expect(calc.version, equals(1));
        expect(calc.currency, equals('KWD'));
        expect(calc.subtotal, equals('7.500'));
        expect(calc.sourcingFee, equals('2.500'));
        expect(calc.totalAmount, equals('10.000'));
        expect(calc.items.length, equals(1));
        expect(calc.items.first.itemId, equals('qitem-1'));
        expect(calc.items.first.quantity, equals(5));
        expect(calc.items.first.lineTotal, equals('7.500'));
      },
    );

    test(
      '3. QuotationAcceptanceSnapshotModel parses accepted quotation snapshot correctly',
      () {
        final json = {
          'acceptedAt': '2026-11-26T12:00:00Z',
          'items': [
            {'itemId': 'qitem-1', 'quantity': 2, 'unitPrice': '1.500'},
          ],
          'subtotal': '3.000',
          'taxAmount': '0.000',
          'sourcingFee': '2.500',
          'sourcingFeeTax': '0.000',
          'totalAmount': '5.500',
        };

        final snapshot = QuotationAcceptanceSnapshotModel.fromJson(json);

        expect(snapshot.acceptedAt, equals('2026-11-26T12:00:00Z'));
        expect(snapshot.subtotal, equals('3.000'));
        expect(snapshot.sourcingFee, equals('2.500'));
        expect(snapshot.totalAmount, equals('5.500'));
        expect(snapshot.items.length, equals(1));
      },
    );

    test(
      '4. Expiration detection correctly identifies past expiresAt dates',
      () {
        final jsonExpired = {
          'id': 'quote-exp',
          'requestId': 'req-exp',
          'tenantId': 'tenant-a',
          'version': 1,
          'status': 'PUBLISHED',
          'currency': 'KWD',
          'sourcingDays': 1,
          'validityHours': 24,
          'sourcingFee': '0.000',
          'sourcingFeeTax': '0.000',
          'createdAt': '2020-01-01T10:00:00Z',
          'expiresAt': '2020-01-02T10:00:00Z', // Past date
        };

        final quotationExpired = SpecialOrderQuotationModel.fromJson(
          jsonExpired,
        );
        expect(quotationExpired.isExpired, isTrue);
      },
    );

    test('5. Parses customer quotation directly under response.data[data]', () {
      final responseData = {
        'success': true,
        'message': 'Request successful',
        'data': {
          'quotationId': 'ebeab976-817c-422f-b288-81c886db9ade',
          'version': 1,
          'status': 'PUBLISHED',
          'currency': 'KWD',
          'sourcingFee': '10.000',
          'availableProducts': [
            {
              'id': 'p-1',
              'type': 'AVAILABLE',
              'name': 'sugar 500 gm',
              'offeredQuantity': 2,
              'unitPrice': '30.000',
              'hasImage': true,
            },
            {
              'id': 'p-2',
              'type': 'AVAILABLE',
              'name': 'parmasian turkey',
              'offeredQuantity': 1,
              'unitPrice': '230.000',
              'hasImage': false,
            },
          ],
          'suggestedProducts': [
            {
              'id': 's-1',
              'type': 'SUGGESTED',
              'name': 'stivia sugar',
              'offeredQuantity': 1,
              'unitPrice': '0.000',
              'hasImage': false,
            },
          ],
          'acceptance': null,
        },
      };

      final dataMap = responseData['data'] as Map<String, dynamic>;
      final quotationMap =
          (dataMap.containsKey('current') && dataMap['current'] != null)
          ? dataMap['current'] as Map<String, dynamic>
          : dataMap;

      final quotation = SpecialOrderQuotationModel.fromJson(quotationMap);

      expect(quotation.id, equals('ebeab976-817c-422f-b288-81c886db9ade'));
      expect(quotation.currency, equals('KWD'));
      expect(quotation.sourcingFee, equals('10.000'));
      expect(quotation.availableProducts.length, equals(2));
      expect(quotation.availableProducts[0].name, equals('sugar 500 gm'));
      expect(quotation.availableProducts[0].hasImage, isTrue);
      expect(quotation.availableProducts[1].name, equals('parmasian turkey'));
      expect(quotation.availableProducts[1].hasImage, isFalse);
      expect(quotation.suggestedProducts.length, equals(1));
      expect(quotation.suggestedProducts[0].name, equals('stivia sugar'));
      expect(quotation.acceptance, isNull);
    });

    test(
      '6. Parses QuotationCalculationResultModel using backend productsTotalIncludingTax & totalBeforeShipping',
      () {
        final json = {
          'quotationId': 'ebeab976-817c-422f-b288-81c886db9ade',
          'version': 1,
          'currency': 'KWD',
          'productsSubtotalBeforeTax': '950.000',
          'productsTax': '0.000',
          'productsTotalIncludingTax': '950.000',
          'sourcingFee': '10.000',
          'sourcingFeeTax': '0.000',
          'totalBeforeShipping': '960.000',
          'items': [
            {
              'itemId': 's-1',
              'selectedQuantity': 1,
              'unitPrice': '500.000',
              'subtotalBeforeTax': '500.000',
              'taxAmount': '0.000',
              'totalIncludingTax': '500.000',
            },
            {
              'itemId': 's-2',
              'selectedQuantity': 1,
              'unitPrice': '450.000',
              'subtotalBeforeTax': '450.000',
              'taxAmount': '0.000',
              'totalIncludingTax': '450.000',
            },
          ],
        };

        final calc = QuotationCalculationResultModel.fromJson(json);

        expect(
          calc.quotationId,
          equals('ebeab976-817c-422f-b288-81c886db9ade'),
        );
        expect(calc.subtotal, equals('950.000'));
        expect(calc.taxAmount, equals('0.000'));
        expect(calc.sourcingFee, equals('10.000'));
        expect(calc.totalAmount, equals('960.000'));
        expect(calc.items.length, equals(2));
        expect(calc.items[0].lineTotal, equals('500.000'));
        expect(calc.items[1].lineTotal, equals('450.000'));
      },
    );
  });
}

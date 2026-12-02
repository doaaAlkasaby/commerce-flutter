import 'package:flutter_test/flutter_test.dart';

import 'package:ecommerce/features/special_orders/models/confirmed_special_order_model.dart';
import 'package:ecommerce/features/special_orders/models/special_checkout_models.dart';
import 'package:ecommerce/features/special_orders/models/special_order_payment_models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('SO.7D Special Checkout Data Models & Integration Tests', () {
    test(
      '1. SpecialCheckoutContextModel parses accepted quotation context correctly',
      () {
        final json = {
          'acceptanceId': 'acc-101',
          'quotationId': 'quote-101',
          'quotationVersion': 1,
          'acceptedAt': '2026-11-27T16:00:00Z',
          'products': [
            {'itemId': 'item-1', 'name': 'Panadol Extra', 'quantity': 2},
          ],
          'acceptedFinancials': {
            'productsTotalIncludingTax': '30.000',
            'sourcingFeeTotalIncludingTax': '10.000',
          },
          'quotationNotes': 'Accepted by customer',
          'estimatedSourcingDays': 3,
          'currency': 'KWD',
          'quotedPaymentTerms': [
            {'method': 'CASH_ON_FULFILLMENT'},
          ],
        };

        final ctx = SpecialCheckoutContextModel.fromJson(json);

        expect(ctx.acceptanceId, equals('acc-101'));
        expect(ctx.quotationId, equals('quote-101'));
        expect(ctx.quotationVersion, equals(1));
        expect(ctx.estimatedSourcingDays, equals(3));
        expect(ctx.currency, equals('KWD'));
        expect(ctx.products.length, equals(1));
        expect(
          ctx.acceptedFinancials?.productsTotalIncludingTax,
          equals('30.000'),
        );
      },
    );

    test(
      '2. SpecialCheckoutOptionsModel parses saved addresses, pickup locations, and payment terms correctly',
      () {
        final json = {
          'savedAddresses': [
            {
              'id': 'addr-1',
              'street': 'Street 10',
              'city': 'Kuwait City',
              'countryCode': 'KW',
              'isDefault': true,
            },
          ],
          'eligiblePickupLocations': [
            {
              'id': 'loc-1',
              'name': 'Salmiya Central Branch',
              'address': 'Salem Al-Mubarak St',
              'countryCode': 'KW',
            },
          ],
          'availablePaymentTerms': [
            {'method': 'CASH_ON_FULFILLMENT', 'executable': true},
          ],
        };

        final options = SpecialCheckoutOptionsModel.fromJson(json);

        expect(options.savedAddresses.length, equals(1));
        expect(options.savedAddresses.first['id'], equals('addr-1'));
        expect(options.eligiblePickupLocations.length, equals(1));
        expect(options.eligiblePickupLocations.first.id, equals('loc-1'));
        expect(
          options.eligiblePickupLocations.first.name,
          equals('Salmiya Central Branch'),
        );
        expect(options.availablePaymentTerms.length, equals(1));
        expect(
          options.availablePaymentTerms.first.method,
          equals('CASH_ON_FULFILLMENT'),
        );
        expect(options.availablePaymentTerms.first.executable, isTrue);
      },
    );

    test(
      '3. SpecialCheckoutPreviewModel parses preview token and financial breakdown correctly',
      () {
        final json = {
          'previewToken':
              '64bit_hex_token_abcdef1234567890abcdef1234567890abcdef1234567890abcd',
          'fulfillmentMethod': 'HOME_DELIVERY',
          'deliveryAddress': {'id': 'addr-1', 'street': 'Street 10'},
          'selectedPaymentTerms': {
            'method': 'CASH_ON_FULFILLMENT',
            'executable': true,
          },
          'financials': {
            'currency': 'KWD',
            'productsSubtotalBeforeTax': '950.000',
            'productsTax': '0.000',
            'productsTotalIncludingTax': '950.000',
            'sourcingFeeSubtotalBeforeTax': '10.000',
            'sourcingFeeTax': '0.000',
            'sourcingFeeTotalIncludingTax': '10.000',
            'shippingSubtotalBeforeTax': '2.000',
            'shippingTax': '0.000',
            'shippingTotalIncludingTax': '2.000',
            'grandTotal': '962.000',
          },
          'deliveryEstimate': '2-3 business days',
        };

        final preview = SpecialCheckoutPreviewModel.fromJson(json);

        expect(preview.previewToken, startsWith('64bit_hex_token'));
        expect(preview.fulfillmentMethod, equals('HOME_DELIVERY'));
        expect(
          preview.selectedPaymentTerms?.method,
          equals('CASH_ON_FULFILLMENT'),
        );
        expect(preview.financials.currency, equals('KWD'));
        expect(preview.financials.productsTotalIncludingTax, equals('950.000'));
        expect(
          preview.financials.sourcingFeeTotalIncludingTax,
          equals('10.000'),
        );
        expect(preview.financials.shippingTotalIncludingTax, equals('2.000'));
        expect(preview.financials.grandTotal, equals('962.000'));
        expect(preview.deliveryEstimate, equals('2-3 business days'));
      },
    );

    test(
      '4. SpecialCheckoutFinancialsModel throws FormatException on missing required financial fields',
      () {
        final jsonMissingGrandTotal = {
          'currency': 'KWD',
          'productsTotalIncludingTax': '100.000',
        };
        expect(
          () => SpecialCheckoutFinancialsModel.fromJson(jsonMissingGrandTotal),
          throwsA(isA<FormatException>()),
        );
      },
    );

    test(
      '5. SpecialCheckoutShippingOptionModel parses shipping options correctly',
      () {
        final json = {
          'code': 'EXPRESS',
          'name': 'Express Courier',
          'shippingSubtotalBeforeTax': '5.000',
          'shippingTax': '0.000',
          'shippingTotalIncludingTax': '5.000',
          'deliveryEstimate': '1 business day',
        };

        final option = SpecialCheckoutShippingOptionModel.fromJson(json);

        expect(option.code, equals('EXPRESS'));
        expect(option.name, equals('Express Courier'));
        expect(option.shippingTotalIncludingTax, equals('5.000'));
        expect(option.deliveryEstimate, equals('1 business day'));
      },
    );

    test(
      '6. SpecialCheckoutPaymentTermModel parses deposit and remaining balance correctly',
      () {
        final json = {
          'method': 'DEPOSIT_PLUS_CASH_BALANCE',
          'executable': true,
          'deposit': {
            'depositAmount': '100.000',
            'remainingBalance': '400.000',
          },
        };

        final term = SpecialCheckoutPaymentTermModel.fromJson(json);

        expect(term.method, equals('DEPOSIT_PLUS_CASH_BALANCE'));
        expect(term.executable, isTrue);
        expect(term.initialPaymentAmount, equals('100.000'));
        expect(term.remainingBalance, equals('400.000'));
      },
    );

    test(
      '7. SO.7D.2 — Parses SR-1005 exact backend context and options response envelopes',
      () {
        final contextJson = {
          'requestId': 'b2a7357e-e82d-44ac-a0b7-6a6026d18ab0',
          'requestNumber': 'SR-1005',
          'acceptanceId': '73f5977a-cc52-4797-a2d2-7a17a66f4fe0',
          'quotationId': 'd68a8d18-1000-44c1-a381-4a1470641649',
          'quotationVersion': 1,
          'acceptedAt': '2026-11-27T16:27:59.853Z',
          'products': [
            {
              'itemId': '52ddb827-5de9-4980-bcdf-02f3076b5602',
              'name': 'Orange juice tanc (exported)',
              'selectedQuantity': 1,
              'unitPrice': '500.000',
              'subtotalBeforeTax': '500.000',
              'taxAmount': '0.000',
              'totalIncludingTax': '500.000',
              'hasImage': false,
            },
            {
              'itemId': '067568e7-f60c-4ecb-8a33-c45840c928c2',
              'name': 'Orange juice tanc (kuwait)',
              'selectedQuantity': 1,
              'unitPrice': '450.000',
              'subtotalBeforeTax': '450.000',
              'taxAmount': '0.000',
              'totalIncludingTax': '450.000',
              'hasImage': false,
            },
          ],
          'acceptedFinancials': {
            'productsSubtotalBeforeTax': '950.000',
            'productsTax': '0.000',
            'productsTotalIncludingTax': '950.000',
            'sourcingFeeSubtotalBeforeTax': '10.000',
            'sourcingFeeTax': '0.000',
            'sourcingFeeTotalIncludingTax': '10.000',
          },
          'quotationNotes': null,
          'estimatedSourcingDays': 5,
          'currency': 'KWD',
          'quotedPaymentTerms': [
            {'method': 'CASH_ON_FULFILLMENT'},
          ],
        };

        final ctx = SpecialCheckoutContextModel.fromJson(contextJson);

        expect(ctx.requestNumber, equals('SR-1005'));
        expect(ctx.products.length, equals(2));
        expect(ctx.products[0].name, equals('Orange juice tanc (exported)'));
        expect(ctx.products[0].selectedQuantity, equals(1));
        expect(ctx.products[0].unitPrice, equals('500.000'));
        expect(ctx.products[1].name, equals('Orange juice tanc (kuwait)'));
        expect(ctx.products[1].selectedQuantity, equals(1));
        expect(ctx.products[1].unitPrice, equals('450.000'));
        expect(
          ctx.acceptedFinancials?.productsTotalIncludingTax,
          equals('950.000'),
        );
        expect(
          ctx.acceptedFinancials?.sourcingFeeTotalIncludingTax,
          equals('10.000'),
        );
        expect(ctx.acceptedFinancials?.totalBeforeShipping, equals('960.000'));
        expect(ctx.quotedPaymentTerms.length, equals(1));
        expect(
          ctx.quotedPaymentTerms.first.method,
          equals('CASH_ON_FULFILLMENT'),
        );

        final optionsJson = {
          'acceptanceId': '73f5977a-cc52-4797-a2d2-7a17a66f4fe0',
          'deliveryAddresses': [
            {
              'id': '93050c70-c6b0-4009-a02e-c61f6b7d5c1e',
              'firstName': 'Development',
              'lastName': 'Customer',
              'addressLine1': 'Development delivery address',
              'city': 'Kuwait City',
              'country': 'KW',
            },
            {
              'id': '7df1e030-a671-4502-bebe-271cd21c0def',
              'firstName': 'Test',
              'lastName': 'Customer',
              'addressLine1': 'Test saved address',
              'city': 'Kuwait City',
              'country': 'KW',
            },
          ],
          'pickupLocations': [],
        };

        final options = SpecialCheckoutOptionsModel.fromJson(optionsJson);

        expect(options.savedAddresses.length, equals(2));
        expect(
          options.savedAddresses[0]['id'],
          equals('93050c70-c6b0-4009-a02e-c61f6b7d5c1e'),
        );
        expect(
          options.savedAddresses[1]['id'],
          equals('7df1e030-a671-4502-bebe-271cd21c0def'),
        );
        expect(options.eligiblePickupLocations, isEmpty);
      },
    );

    test(
      '8. SO.7D.4 — ConfirmedSpecialOrderModel parses exact SO-1005 backend response structure',
      () {
        final json = {
          'id': 'c252108e-105f-41d9-a101-e1af2aae2840',
          'requestId': 'b2a7357e-e82d-44ac-a0b7-6a6026d18ab0',
          'requestNumber': 'SR-1005',
          'orderNumber': 'SO-1005',
          'state': 'PENDING_SOURCING',
          'paymentStatus': 'PENDING',
          'currency': 'KWD',
          'fulfillmentMethod': 'HOME_DELIVERY',
          'deliveryAddress': {
            'id': '93050c70-c6b0-4009-a02e-c61f6b7d5c1e',
            'addressLine1': 'Development delivery address',
            'city': 'Kuwait City',
            'countryCode': 'KW',
          },
          'shippingMethod': {
            'code': 'standard',
            'name': 'Standard delivery',
            'shippingTotalIncludingTax': '3.750',
          },
          'financials': {
            'currency': 'KWD',
            'grandTotal': '963.750',
            'productsTotalIncludingTax': '950.000',
            'shippingTotalIncludingTax': '3.750',
            'sourcingFeeTotalIncludingTax': '10.000',
          },
          'paymentTerms': {'method': 'CASH_ON_FULFILLMENT', 'executable': true},
          'paymentSummary': {
            'currency': 'KWD',
            'grandTotal': '963.750',
            'requiredInitialPayment': '0.000',
            'verifiedCollected': '0.000',
            'outstanding': '963.750',
            'status': 'PENDING',
          },
          'initialPayment': '0.000',
          'remainingBalance': '963.750',
          'estimatedSourcingDays': 5,
          'items': [
            {
              'name': 'Orange juice tanc (exported)',
              'quantity': 1,
              'unitPrice': '500.000',
              'totalIncludingTax': '500.000',
            },
            {
              'name': 'Orange juice tanc (kuwait)',
              'quantity': 1,
              'unitPrice': '450.000',
              'totalIncludingTax': '450.000',
            },
          ],
        };

        final order = ConfirmedSpecialOrderModel.fromJson(json);

        expect(order.id, equals('c252108e-105f-41d9-a101-e1af2aae2840'));
        expect(order.orderNumber, equals('SO-1005'));
        expect(order.requestNumber, equals('SR-1005'));
        expect(order.status, equals('PENDING_SOURCING'));
        expect(order.paymentStatus, equals('PENDING'));
        expect(order.fulfillmentStatus, equals('HOME_DELIVERY'));
        expect(order.currency, equals('KWD'));
        expect(order.subtotal, equals('950.000'));
        expect(order.sourcingFee, equals('10.000'));
        expect(order.shippingFee, equals('3.750'));
        expect(order.totalAmount, equals('963.750'));
        expect(order.initialPayment, equals('0.000'));
        expect(order.remainingBalance, equals('963.750'));
        expect(order.paymentMethod, equals('CASH_ON_FULFILLMENT'));
        expect(order.estimatedSourcingDays, equals(5));
        expect(order.items.length, equals(2));
        expect(order.items[0].name, equals('Orange juice tanc (exported)'));
        expect(order.items[1].name, equals('Orange juice tanc (kuwait)'));
      },
    );

    test(
      '9. SO.7D.7 — ConfirmedSpecialOrderModel parses SO-1003 large financials correctly',
      () {
        final json = {
          'id': 'order-1003',
          'orderNumber': 'SO-1003',
          'requestNumber': 'SR-1003',
          'state': 'READY_FOR_FULFILLMENT',
          'paymentStatus': 'PAID',
          'currency': 'KWD',
          'fulfillmentMethod': 'STORE_PICKUP',
          'financials': {
            'currency': 'KWD',
            'productsTotalIncludingTax': '57560.000',
            'sourcingFeeTotalIncludingTax': '10.000',
            'shippingTotalIncludingTax': '3.750',
            'productsTax': '0.000',
            'grandTotal': '57573.750',
          },
          'paymentSummary': {
            'currency': 'KWD',
            'grandTotal': '57573.750',
            'requiredInitialPayment': '10000.000',
            'verifiedCollected': '57573.750',
            'outstanding': '0.000',
            'status': 'PAID',
          },
          'initialPayment': '10000.000',
          'remainingBalance': '47573.750',
          'estimatedSourcingDays': 3,
          'items': [
            {
              'name': 'Stivia sugar',
              'quantity': 250,
              'unitPrice': '0.000',
              'totalIncludingTax': '0.000',
            },
            {
              'name': 'Sugar 500 gm',
              'quantity': 2,
              'unitPrice': '30.000',
              'totalIncludingTax': '60.000',
            },
            {
              'name': 'Parmasian turkey',
              'quantity': 250,
              'unitPrice': '230.000',
              'totalIncludingTax': '57500.000',
            },
          ],
        };

        final order = ConfirmedSpecialOrderModel.fromJson(json);

        expect(order.orderNumber, equals('SO-1003'));
        expect(order.status, equals('READY_FOR_FULFILLMENT'));
        expect(order.paymentStatus, equals('PAID'));
        expect(order.fulfillmentStatus, equals('STORE_PICKUP'));
        expect(order.subtotal, equals('57560.000'));
        expect(order.sourcingFee, equals('10.000'));
        expect(order.shippingFee, equals('3.750'));
        expect(order.totalAmount, equals('57573.750'));
        expect(order.initialPayment, equals('10000.000'));
        expect(order.verifiedCollected, equals('57573.750'));
        expect(order.outstanding, equals('0.000'));
        expect(order.items.length, equals(3));
        expect(order.items[0].quantity, equals(250));
        expect(order.items[2].totalIncludingTax, equals('57500.000'));
      },
    );

    test(
      '10. SO.7E.1 — SpecialOrderPaymentSummaryModel parses exact backend contract',
      () {
        final json = {
          'currency': 'KWD',
          'grandTotal': '963.750',
          'requiredInitialPayment': '0.000',
          'verifiedCollected': '0.000',
          'outstanding': '963.750',
          'status': 'PENDING',
          'initialPaymentDeadline': null,
          'initialSourcingPrerequisiteSatisfied': true,
          'furtherPaymentAllowed': true,
          'onlinePaymentPrerequisiteSatisfied': true,
          'financialConflict': null,
          'obligations': [
            {
              'id': 'obl-101',
              'type': 'REMAINING_BALANCE',
              'method': 'CASH',
              'amount': '963.750',
              'status': 'PENDING',
              'payable': true,
              'deadline': null,
            },
          ],
        };

        final summary = SpecialOrderPaymentSummaryModel.fromJson(json);

        expect(summary.grandTotal, equals('963.750'));
        expect(summary.requiredInitialPayment, equals('0.000'));
        expect(summary.verifiedCollected, equals('0.000'));
        expect(summary.outstanding, equals('963.750'));
        expect(summary.status, equals('PENDING'));
        expect(summary.initialSourcingPrerequisiteSatisfied, isTrue);
        expect(summary.furtherPaymentAllowed, isTrue);
        expect(summary.obligations.length, equals(1));
        expect(summary.obligations.first.id, equals('obl-101'));
        expect(summary.obligations.first.type, equals('REMAINING_BALANCE'));
        expect(summary.obligations.first.payable, isTrue);
      },
    );

    test(
      '11. SO.7E.1 — SpecialOrderPaymentAttemptModel parses attempt detail contract',
      () {
        final json = {
          'id': 'att-101',
          'obligationId': 'obl-101',
          'status': 'PENDING',
          'amount': '963.750',
          'currency': 'KWD',
          'invoiceId': 'inv-99',
          'checkoutUrl': 'https://payment.myfatoorah.com/pay/inv-99',
          'createdAt': '2026-11-27T19:00:00Z',
        };

        final attempt = SpecialOrderPaymentAttemptModel.fromJson(json);

        expect(attempt.id, equals('att-101'));
        expect(attempt.obligationId, equals('obl-101'));
        expect(attempt.status, equals('PENDING'));
        expect(attempt.amount, equals('963.750'));
        expect(attempt.currency, equals('KWD'));
        expect(attempt.invoiceId, equals('inv-99'));
        expect(
          attempt.checkoutUrl,
          equals('https://payment.myfatoorah.com/pay/inv-99'),
        );
      },
    );

    test(
      '12. SO.7E.1 — SpecialOrderPaymentSummaryModel throws FormatException on missing required financial fields',
      () {
        final jsonMissingOutstanding = {
          'grandTotal': '963.750',
          'requiredInitialPayment': '0.000',
          'verifiedCollected': '0.000',
          'status': 'PENDING',
        };

        expect(
          () =>
              SpecialOrderPaymentSummaryModel.fromJson(jsonMissingOutstanding),
          throwsA(isA<FormatException>()),
        );
      },
    );
  });
}

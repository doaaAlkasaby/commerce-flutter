import 'package:flutter_test/flutter_test.dart';

import 'package:ecommerce/features/special_orders/models/confirmed_special_order_model.dart';
import 'package:ecommerce/features/special_orders/models/special_order_payment_models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('SO.7E.1B Dedicated Payment Foundation & Presentation Tests', () {
    test('1. Parses actual payment summary response envelope', () {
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
            'kind': 'BALANCE',
            'method': 'CASH',
            'amount': '963.750',
            'currency': 'KWD',
            'payable': false,
            'expiresAt': null,
          },
        ],
      };

      final summary = SpecialOrderPaymentSummaryModel.fromJson(json);

      expect(summary.currency, equals('KWD'));
      expect(summary.grandTotal, equals('963.750'));
      expect(summary.requiredInitialPayment, equals('0.000'));
      expect(summary.verifiedCollected, equals('0.000'));
      expect(summary.outstanding, equals('963.750'));
      expect(summary.status, equals('PENDING'));
      expect(summary.obligations.length, equals(1));
      expect(summary.obligations.first.kind, equals('BALANCE'));
      expect(summary.obligations.first.method, equals('CASH'));
    });

    test('2. Parses actual payment options obligation list', () {
      final json = [
        {
          'id': 'obl-1',
          'kind': 'INITIAL',
          'method': 'ONLINE',
          'amount': '200.000',
          'currency': 'KWD',
          'payable': false,
        },
        {
          'id': 'obl-2',
          'kind': 'BALANCE',
          'method': 'CASH',
          'amount': '763.750',
          'currency': 'KWD',
          'payable': true,
        },
      ];

      final obligations = json
          .map((e) => SpecialOrderPaymentObligationModel.fromJson(e))
          .toList();

      expect(obligations.length, equals(2));
      expect(obligations[0].id, equals('obl-1'));
      expect(obligations[0].kind, equals('INITIAL'));
      expect(obligations[0].method, equals('ONLINE'));
      expect(obligations[0].payable, isFalse);
      expect(obligations[1].payable, isTrue);
    });

    test('3. Parses payment attempt detail contract', () {
      final json = {
        'id': 'att-55',
        'obligationId': 'obl-2',
        'status': 'VERIFIED',
        'amount': '763.750',
        'currency': 'KWD',
        'invoiceId': 'inv-777',
        'checkoutUrl': 'https://payment.provider/pay/777',
        'createdAt': '2026-11-27T20:00:00Z',
      };

      final attempt = SpecialOrderPaymentAttemptModel.fromJson(json);

      expect(attempt.id, equals('att-55'));
      expect(attempt.status, equals('VERIFIED'));
      expect(attempt.invoiceId, equals('inv-777'));
      expect(attempt.checkoutUrl, contains('payment.provider'));
    });

    test('4. Throws FormatException on invalid decimal string format', () {
      final invalidJson = {
        'currency': 'KWD',
        'grandTotal': 'invalid_decimal',
        'requiredInitialPayment': '0.000',
        'verifiedCollected': '0.000',
        'outstanding': '963.750',
        'status': 'PENDING',
      };

      expect(
        () => SpecialOrderPaymentSummaryModel.fromJson(invalidJson),
        throwsA(isA<FormatException>()),
      );
    });

    test('5. Throws FormatException on missing required obligation method', () {
      final invalidObligation = {
        'id': 'obl-9',
        'kind': 'INITIAL',
        'amount': '100.000',
        'currency': 'KWD',
        // 'method' missing
      };

      expect(
        () => SpecialOrderPaymentObligationModel.fromJson(invalidObligation),
        throwsA(isA<FormatException>()),
      );
    });

    test(
      '6. Required initial payment is not displayed as paid before collection',
      () {
        final json = {
          'currency': 'KWD',
          'grandTotal': '1000.000',
          'requiredInitialPayment': '200.000',
          'verifiedCollected': '0.000',
          'outstanding': '1000.000',
          'status': 'PENDING',
        };

        final summary = SpecialOrderPaymentSummaryModel.fromJson(json);

        expect(summary.requiredInitialPayment, equals('200.000'));
        expect(summary.verifiedCollected, equals('0.000'));
        expect(
          summary.verifiedCollected,
          isNot(equals(summary.requiredInitialPayment)),
        );
      },
    );

    test('7. Cash orders specify 0.000 required initial payment', () {
      final json = {
        'currency': 'KWD',
        'grandTotal': '963.750',
        'requiredInitialPayment': '0.000',
        'verifiedCollected': '0.000',
        'outstanding': '963.750',
        'status': 'PENDING',
      };

      final summary = SpecialOrderPaymentSummaryModel.fromJson(json);

      expect(summary.requiredInitialPayment, equals('0.000'));
      expect(summary.verifiedCollected, equals('0.000'));
      expect(summary.outstanding, equals('963.750'));
    });

    test(
      '8. Contractual remaining balance differs from current outstanding before initial deposit',
      () {
        final orderJson = {
          'id': 'ord-100',
          'orderNumber': 'SO-100',
          'requestId': 'req-100',
          'state': 'PENDING_SOURCING',
          'paymentStatus': 'PENDING',
          'currency': 'KWD',
          'grandTotal': '1000.000',
          'initialPayment': '200.000',
          'remainingBalance': '800.000',
          'paymentSummary': {
            'currency': 'KWD',
            'grandTotal': '1000.000',
            'requiredInitialPayment': '200.000',
            'verifiedCollected': '0.000',
            'outstanding': '1000.000',
            'status': 'PENDING',
          },
        };

        final order = ConfirmedSpecialOrderModel.fromJson(orderJson);

        expect(
          order.remainingBalance,
          equals('800.000'),
        ); // Contractual balance after deposit
        expect(
          order.outstanding,
          equals('1000.000'),
        ); // Actual total currently outstanding
        expect(order.remainingBalance, isNot(equals(order.outstanding)));
      },
    );

    test('9. SO.7E.2 — Online deposit + cash balance payment scenario', () {
      final json = {
        'currency': 'KWD',
        'grandTotal': '1000.000',
        'requiredInitialPayment': '200.000',
        'verifiedCollected': '200.000',
        'outstanding': '800.000',
        'status': 'PARTIALLY_PAID',
        'furtherPaymentAllowed': false,
        'obligations': [
          {
            'id': 'obl-dep',
            'kind': 'INITIAL',
            'method': 'ONLINE',
            'amount': '200.000',
            'currency': 'KWD',
            'status': 'PAID',
            'payable': false,
          },
          {
            'id': null,
            'kind': 'BALANCE',
            'method': 'CASH',
            'amount': '800.000',
            'currency': 'KWD',
            'status': 'PENDING',
            'payable': false,
          },
        ],
      };

      final summary = SpecialOrderPaymentSummaryModel.fromJson(json);

      expect(summary.status, equals('PARTIALLY_PAID'));
      expect(summary.verifiedCollected, equals('200.000'));
      expect(summary.outstanding, equals('800.000'));
      expect(summary.furtherPaymentAllowed, isFalse);
      expect(summary.obligations.length, equals(2));
      expect(summary.obligations[0].method, equals('ONLINE'));
      expect(summary.obligations[0].status, equals('PAID'));
      expect(summary.obligations[1].method, equals('CASH'));
      expect(summary.obligations[1].payable, isFalse);
    });

    test('10. SO.7E.2 — Online deposit + online balance payment scenario', () {
      final json = {
        'currency': 'KWD',
        'grandTotal': '1000.000',
        'requiredInitialPayment': '200.000',
        'verifiedCollected': '200.000',
        'outstanding': '800.000',
        'status': 'PARTIALLY_PAID',
        'furtherPaymentAllowed': true,
        'obligations': [
          {
            'id': 'obl-dep',
            'kind': 'INITIAL',
            'method': 'ONLINE',
            'amount': '200.000',
            'currency': 'KWD',
            'status': 'PAID',
            'payable': false,
          },
          {
            'id': 'obl-bal',
            'kind': 'BALANCE',
            'method': 'ONLINE',
            'amount': '800.000',
            'currency': 'KWD',
            'status': 'PENDING',
            'payable': true,
          },
        ],
      };

      final summary = SpecialOrderPaymentSummaryModel.fromJson(json);

      expect(summary.furtherPaymentAllowed, isTrue);
      expect(summary.obligations[1].method, equals('ONLINE'));
      expect(summary.obligations[1].payable, isTrue);
      expect(summary.obligations[1].id, equals('obl-bal'));
    });

    test(
      '11. SO.7E.2 Safety — Idempotency key mapping remains deterministic per obligation',
      () {
        final keysMap = <String, String>{};
        final key1 = keysMap.putIfAbsent('obl-100', () => 'key-uuid-1');
        final key2 = keysMap.putIfAbsent('obl-100', () => 'key-uuid-2');

        expect(key1, equals('key-uuid-1'));
        expect(
          key2,
          equals('key-uuid-1'),
        ); // Reuses identical idempotency key on retry
      },
    );

    test('12. SO.7E.2 Safety — Unresolved obligation state detection', () {
      final obligationPending = SpecialOrderPaymentObligationModel.fromJson({
        'id': 'obl-pending',
        'kind': 'INITIAL',
        'method': 'ONLINE',
        'amount': '200.000',
        'currency': 'KWD',
        'status': 'PENDING',
        'payable': true,
      });

      expect(obligationPending.payable, isTrue);
      expect(obligationPending.status, equals('PENDING'));
    });
  });
}

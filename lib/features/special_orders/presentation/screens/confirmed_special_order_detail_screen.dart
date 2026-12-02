import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/app_date_utils.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_price_text.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';

import 'package:uuid/uuid.dart';

import '../../../checkout/utils/payment_url_launcher.dart';
import '../../models/confirmed_special_order_model.dart';
import '../../models/special_order_payment_models.dart';
import '../providers/special_orders_provider.dart';
import '../widgets/special_orders_ui_components.dart';
import 'special_order_request_detail_screen.dart';

String _formatSpecialOrdersDate(String rawDate, AppLanguage currentLang) {
  return AppDateUtils.formatDate(
    rawDate,
    format: 'dd MMM yyyy · HH:mm',
    isArabic: currentLang == AppLanguage.ar,
  );
}

String _localizePaymentStatus(String status, AppStrings strings) {
  final s = status.toUpperCase().trim();
  switch (s) {
    case 'PENDING':
    case 'UNPAID':
      return strings.get('payment_status_pending');
    case 'PARTIALLY_PAID':
      return strings.get('payment_status_partially_paid');
    case 'PAID':
      return strings.get('payment_status_paid');
    case 'REFUNDED':
      return strings.get('payment_status_refunded');
    case 'FAILED':
      return strings.get('payment_status_failed');
    default:
      return status;
  }
}

class ConfirmedSpecialOrderDetailScreen extends ConsumerWidget {
  final String orderId;

  const ConfirmedSpecialOrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(confirmedSpecialOrderDetailProvider(orderId));
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      appBar: AppBar(
        leading: Container(
          margin: EdgeInsets.all(8.w(context)),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface
                : Colors.white.withValues(alpha: 0.8),
            shape: BoxShape.circle,
            border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
          ),
          child: const BackButton(),
        ),
        title: Text(
          strings.confirmedSpecialOrderDetails,
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: orderAsync.when(
          data: (order) {
            if (order == null) {
              return Center(child: Text(strings.failedToLoadSpecialOrders));
            }

            final isCashOnFulfillment =
                order.paymentMethod == 'CASH_ON_FULFILLMENT';
            final isPickup = order.fulfillmentStatus == 'STORE_PICKUP';

            final paymentMethodLabel = isCashOnFulfillment
                ? (isPickup ? strings.cashOnPickup : strings.cashOnDelivery)
                : order.paymentMethod;

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.all(16.w(context)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Section A: Order Overview Card
                        _orderOverviewCard(
                          context,
                          order,
                          strings,
                          currentLang,
                        ),

                        SizedBox(height: 16.h(context)),

                        // Section B: Order Progress Stepper
                        SpecialOrderProgress(
                          status: order.status,
                          fulfillmentStatus: order.fulfillmentStatus,
                          strings: strings,
                        ),

                        SizedBox(height: 16.h(context)),

                        // Section C: Ordered Products
                        if (order.items.isNotEmpty)
                          ..._orderItemsWidget(context, order, strings),

                        // Section D: Fulfillment Details Card
                        ..._deliveryMethodWidget(context, order, strings,isPickup),

                        // Section E: Payment Details Card
                        Text(
                          strings.get('payment_method'),
                          style: context.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8.h(context)),
                        _PaymentDetailsCard(
                          order: order,
                          paymentMethodLabel: paymentMethodLabel,
                          isCashOnFulfillment: isCashOnFulfillment,
                          isPickup: isPickup,
                          strings: strings,
                          isDark: isDark,
                        ),

                        SizedBox(height: 16.h(context)),

                        // Section F: Complete Price Summary
                        Text(
                          strings.priceSummary,
                          style: context.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8.h(context)),
                        SpecialOrderSurfaceCard(
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.productsSubtotal,
                                    style: context.textTheme.bodyMedium,
                                  ),
                                  AppPriceTextRow(
                                    price: order.subtotal,
                                    currency: order.currency,
                                    color: context.textTheme.bodySmall?.color,
                                  ),
                                ],
                              ),
                              SizedBox(height: 8.h(context)),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.sourcingFee,
                                    style: context.textTheme.bodyMedium,
                                  ),
                                  AppPriceTextRow(
                                    price: order.sourcingFee,
                                    currency: order.currency,
                                    color: context.textTheme.bodySmall?.color,
                                  ),
                                ],
                              ),
                              SizedBox(height: 8.h(context)),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.shippingLabel,
                                    style: context.textTheme.bodyMedium,
                                  ),
                                  AppPriceTextRow(
                                    price: order.shippingFee,
                                    currency: order.currency,
                                    color: context.textTheme.bodySmall?.color,
                                  ),
                                ],
                              ),
                              SizedBox(height: 8.h(context)),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.taxLabel,
                                    style: context.textTheme.bodyMedium,
                                  ),
                                  AppPriceTextRow(
                                    price: order.taxAmount,
                                    currency: order.currency,
                                    color: context.textTheme.bodySmall?.color,
                                  ),
                                ],
                              ),
                              Divider(height: 24.h(context)),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    strings.total,
                                    style: context.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  AppPriceTextRow(
                                    price: order.totalAmount,
                                    currency: order.currency,
                                    isLarge: true,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 24.h(context)),
                      ],
                    ),
                  ),
                ),

                // Section G: View Original Request Action
                if (order.requestId.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.all(16.w(context)),
                    child: AppButton(
                      text: strings.get('view_original_request'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SpecialOrderRequestDetailScreen(
                              requestId: order.requestId,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => AppErrorWidget(
            message: strings.failedToLoadSpecialOrders,
            onRetry: () =>
                ref.invalidate(confirmedSpecialOrderDetailProvider(orderId)),
          ),
        ),
      ),
    );
  }

  Widget _orderOverviewCard(
    BuildContext context,
    ConfirmedSpecialOrderModel order,
    AppStrings strings,
    AppLanguage currentLang,
  ) {
    return SpecialOrderSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [SpecialOrderStatusBadge(status: order.status)],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    strings
                        .get('order_number_hash')
                        .replaceAll('{number}', order.orderNumber),
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.copy,
                      size: 16.sp(context),
                      color: AppColors.primary,
                    ),
                    tooltip: strings.copyReferenceSuccess,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: order.orderNumber));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.copyReferenceSuccess)),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          if (order.requestNumber.isNotEmpty) ...[
            SizedBox(height: 2.h(context)),
            Text(
              strings
                  .get('request_number_hash')
                  .replaceAll('{number}', order.requestNumber),
              style: context.textTheme.grayBodySmall,
            ),
          ],
          SizedBox(height: 6.h(context)),

          Text(
            '${strings.sourcingTime}: ${order.estimatedSourcingDays} ${strings.daysLabel}',
            style: context.textTheme.grayBodySmall,
          ),
          SizedBox(height: 4.h(context)),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                _formatSpecialOrdersDate(order.createdAt, currentLang),
                style: context.textTheme.labelMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _orderItemsWidget(
    BuildContext context,
    ConfirmedSpecialOrderModel order,
    AppStrings strings,
  ) {
    return [
      Text(
        strings.get('ordered_items_header'),
        style: context.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
      SizedBox(height: 8.h(context)),
      ...order.items.map(
        (item) => SpecialOrderSurfaceCard(
          margin: EdgeInsets.only(bottom: 8.h(context)),
          child: Row(
            children: [
              if (item.hasImage && item.itemId != null) ...[
                QuotationItemImageView(
                  requestId: order.requestId,
                  quotationId: '',
                  itemId: item.itemId!,
                  width: 44.w(context),
                  height: 44.w(context),
                ),
                SizedBox(width: 10.w(context)),
              ] else ...[
                Container(
                  width: 40.w(context),
                  height: 40.w(context),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10.w(context)),
                  ),
                  child: Icon(
                    Icons.widgets_outlined,
                    size: 20.sp(context),
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 10.w(context)),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: context.textTheme.titleMedium),
                    if (item.specifications != null &&
                        item.specifications!.isNotEmpty)
                      Text(
                        item.specifications!,
                        style: context.textTheme.grayBodySmall,
                      ),
                    SizedBox(height: 2.h(context)),
                    Text(
                      '${strings.get("unit_price_prefix")} ${item.unitPrice} ${order.currency}',
                      style: context.textTheme.grayBodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '×${item.quantity}',
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 2.h(context)),
                  AppPriceTextRow(
                    price: item.totalIncludingTax,
                    currency: order.currency,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      SizedBox(height: 14.h(context)),
    ];
  }

  List<Widget>_deliveryMethodWidget(BuildContext context,
      ConfirmedSpecialOrderModel order,
      AppStrings strings, bool isPickup) {
    return [
      Text(
        strings.deliveryMethod,
        style: context.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
      SizedBox(height: 8.h(context)),
      SpecialOrderSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isPickup
                      ? Icons.storefront
                      : Icons.local_shipping_outlined,
                  color: AppColors.primary,
                  size: 22.sp(context),
                ),
                SizedBox(width: 10.w(context)),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPickup
                            ? strings.storePickup
                            : strings.homeDelivery,
                        style: context.textTheme.titleMedium
                            ?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (order.shippingMethod != null &&
                          order.shippingMethod!['name'] !=
                              null)
                        Text(
                          '${order.shippingMethod!['name']}',
                          style: context.textTheme.grayBodySmall,
                        ),
                    ],
                  ),
                ),
                if (order.shippingFee != '0.000' &&
                    order.shippingFee != '0')
                  AppPriceTextRow(
                    price: order.shippingFee,
                    currency: order.currency,
                  ),
              ],
            ),
            if (isPickup && order.pickupLocation != null) ...[
              SizedBox(height: 8.h(context)),
              Text(
                order.pickupLocation!['name']?.toString() ??
                    '',
                style: context.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 4.h(context)),
              if (order.pickupLocation!['address'] != null)
                Text(
                  '${order.pickupLocation!['address']}',
                  style: context.textTheme.grayBodySmall,
                ),
            ] else if (!isPickup &&
                order.deliveryAddress != null) ...[
              SizedBox(height: 8.h(context)),
              Text(
                '${order.deliveryAddress!['firstName'] ?? ''} ${order.deliveryAddress!['lastName'] ?? ''}'
                    .trim(),
                style: context.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 4.h(context)),
              Text(
                '${order.deliveryAddress!['addressLine1'] ?? order.deliveryAddress!['street'] ?? ''} · ${order.deliveryAddress!['city'] ?? ''} ${order.deliveryAddress!['countryCode'] ?? ''}',
                style: context.textTheme.grayBodySmall,
              ),
              SizedBox(height: 4.h(context)),
              if (order.deliveryAddress!['phone'] != null)
                Text(
                  '${order.deliveryAddress!['phone']}',
                  style: context.textTheme.grayBodySmall,
                ),
            ],
          ],
        ),
      ),

      SizedBox(height: 16.h(context))
    ] ;
  }
}

class _PaymentDetailsCard extends ConsumerStatefulWidget {
  final ConfirmedSpecialOrderModel order;
  final String paymentMethodLabel;
  final bool isCashOnFulfillment;
  final bool isPickup;
  final AppStrings strings;
  final bool isDark;

  const _PaymentDetailsCard({
    required this.order,
    required this.paymentMethodLabel,
    required this.isCashOnFulfillment,
    required this.isPickup,
    required this.strings,
    required this.isDark,
  });

  @override
  ConsumerState<_PaymentDetailsCard> createState() =>
      _PaymentDetailsCardState();
}

class _PaymentDetailsCardState extends ConsumerState<_PaymentDetailsCard>
    with WidgetsBindingObserver {
  bool _isProcessing = false;
  String? _paymentError;
  String? _activeAttemptId;
  final Map<String, String> _idempotencyKeys = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _activeAttemptId != null) {
      _verifyActiveAttempt();
    }
  }

  Future<void> _verifyActiveAttempt() async {
    if (_activeAttemptId == null || _isProcessing) return;

    final currentScope = ref.read(specialOrdersScopeProvider);

    setState(() {
      _isProcessing = true;
      _paymentError = null;
    });

    try {
      final repository = ref.read(specialOrdersRepositoryProvider);
      await repository.verifySpecialPayment(
        orderId: widget.order.id,
        attemptId: _activeAttemptId!,
      );

      if (!mounted || ref.read(specialOrdersScopeProvider) != currentScope) {
        return;
      }

      ref.invalidate(specialOrderPaymentDetailsProvider(widget.order.id));
      ref.invalidate(confirmedSpecialOrderDetailProvider(widget.order.id));
    } catch (e) {
      if (mounted && ref.read(specialOrdersScopeProvider) == currentScope) {
        setState(() {
          _paymentError = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _handleInitiatePayment(
    SpecialOrderPaymentObligationModel obligation,
  ) async {
    if (_isProcessing || obligation.id == null) return;

    final currentScope = ref.read(specialOrdersScopeProvider);

    setState(() {
      _isProcessing = true;
      _paymentError = null;
    });

    try {
      final repository = ref.read(specialOrdersRepositoryProvider);
      final key = _idempotencyKeys.putIfAbsent(
        obligation.id!,
        () => const Uuid().v4(),
      );

      final attempt = await repository.initiateSpecialPayment(
        orderId: widget.order.id,
        obligationId: obligation.id!,
        idempotencyKey: key,
      );

      if (!mounted || ref.read(specialOrdersScopeProvider) != currentScope) {
        return;
      }

      _activeAttemptId = attempt.id;

      if (attempt.checkoutUrl != null && attempt.checkoutUrl!.isNotEmpty) {
        await PaymentUrlLauncher.launchPaymentUrl(attempt.checkoutUrl!);
      } else {
        await _verifyActiveAttempt();
      }
    } catch (e) {
      if (mounted && ref.read(specialOrdersScopeProvider) == currentScope) {
        setState(() {
          _paymentError = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final paymentSummaryAsync = ref.watch(
      specialOrderPaymentDetailsProvider(widget.order.id),
    );

    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);

    return paymentSummaryAsync.when(
      data: (summary) {
        if (summary == null) {
          return SpecialOrderSurfaceCard(
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: AppColors.badgeRed,
                  size: 18.sp(context),
                ),
                SizedBox(width: 8.w(context)),
                Expanded(
                  child: Text(
                    widget.strings.failedToLoadSpecialOrders,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: AppColors.badgeRed,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(
                    specialOrderPaymentDetailsProvider(widget.order.id),
                  ),
                  child: Text(widget.strings.retry),
                ),
              ],
            ),
          );
        }

        final verifiedCollected = summary.verifiedCollected;
        final outstanding = summary.outstanding;
        final rawPaymentStatus = summary.status;
        final paymentStatusLabel = _localizePaymentStatus(
          rawPaymentStatus,
          strings,
        );
        final initialPayment = summary.requiredInitialPayment;

        final hasRequiredInitial =
            !widget.isCashOnFulfillment &&
            initialPayment != '0.000' &&
            initialPayment != '0';

        final showContractualRemaining =
            widget.order.remainingBalance != '0.000' &&
            widget.order.remainingBalance != '0' &&
            widget.order.remainingBalance != outstanding;

        final payableObligation = summary.obligations.firstWhere(
          (o) => o.method == 'ONLINE' && o.payable && o.status != 'PAID',
          orElse: () => const SpecialOrderPaymentObligationModel(
            id: null,
            kind: '',
            method: '',
            amount: '0.000',
            currency: 'KWD',
            payable: false,
            status: '',
          ),
        );

        final canPayOnline =
            payableObligation.id != null && summary.furtherPaymentAllowed;

        final payButtonText = payableObligation.kind == 'INITIAL'
            ? widget.strings.payDeposit
            : (payableObligation.kind == 'BALANCE'
                  ? widget.strings.payRemainingBalance
                  : widget.strings.payNow);

        return SpecialOrderSurfaceCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.strings.get('payment_method'),
                    style: context.textTheme.bodySmall,
                  ),
                  Text(
                    widget.paymentMethodLabel,
                    style: context.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h(context)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.strings.paymentStatus,
                    style: context.textTheme.bodySmall,
                  ),
                  Text(
                    paymentStatusLabel,
                    style: context.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              if (hasRequiredInitial) ...[
                SizedBox(height: 6.h(context)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.strings.requiredInitialPayment,
                      style: context.textTheme.bodySmall,
                    ),
                    AppPriceTextRow(
                      price: initialPayment,
                      currency: summary.currency,
                    ),
                  ],
                ),
              ],
              SizedBox(height: 6.h(context)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.strings.amountPaid,
                    style: context.textTheme.bodySmall,
                  ),
                  AppPriceTextRow(
                    price: verifiedCollected,
                    currency: summary.currency,
                    color: context.textTheme.bodySmall?.color,
                  ),
                ],
              ),
              SizedBox(height: 6.h(context)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.strings.outstandingBalance,
                    style: context.textTheme.bodySmall,
                  ),
                  AppPriceTextRow(
                    price: outstanding,
                    currency: summary.currency,
                    color: context.textTheme.bodySmall?.color,
                  ),
                ],
              ),
              if (showContractualRemaining) ...[
                SizedBox(height: 6.h(context)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.strings.remainingBalance,
                      style: context.textTheme.bodySmall,
                    ),
                    AppPriceTextRow(
                      price: widget.order.remainingBalance,
                      currency: summary.currency,
                    ),
                  ],
                ),
              ],
              if (widget.isCashOnFulfillment) ...[
                SizedBox(height: 10.h(context)),
                Text(
                  widget.isPickup
                      ? widget.strings.paymentDueNoticeCop
                      : widget.strings.paymentDueNoticeCod,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: widget.isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                    fontStyle: FontStyle.italic,
                    fontSize: 11.sp(context),
                  ),
                ),
              ],
              if (canPayOnline) ...[
                SizedBox(height: 12.h(context)),
                AppButton(
                  text: payButtonText,
                  isLoading: _isProcessing,
                  onPressed: _isProcessing
                      ? null
                      : () => _handleInitiatePayment(payableObligation),
                ),
              ],
              if (_activeAttemptId != null && !_isProcessing) ...[
                SizedBox(height: 8.h(context)),
                OutlinedButton.icon(
                  onPressed: _verifyActiveAttempt,
                  icon: Icon(Icons.refresh, size: 16.sp(context)),
                  label: Text(widget.strings.checkPaymentStatus),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.w(context)),
                    ),
                  ),
                ),
              ],
              if (_paymentError != null) ...[
                SizedBox(height: 8.h(context)),
                Text(
                  _paymentError!,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: AppColors.badgeRed,
                  ),
                ),
              ],
            ],
          ),
        );
      },
      loading: () => SpecialOrderSurfaceCard(
        child: Padding(
          padding: EdgeInsets.all(12.w(context)),
          child: const Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (e, st) => SpecialOrderSurfaceCard(
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: AppColors.badgeRed,
              size: 18.sp(context),
            ),
            SizedBox(width: 8.w(context)),
            Expanded(
              child: Text(
                widget.strings.failedToLoadSpecialOrders,
                style: context.textTheme.bodySmall?.copyWith(
                  color: AppColors.badgeRed,
                ),
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(
                specialOrderPaymentDetailsProvider(widget.order.id),
              ),
              child: Text(widget.strings.retry),
            ),
          ],
        ),
      ),
    );
  }
}

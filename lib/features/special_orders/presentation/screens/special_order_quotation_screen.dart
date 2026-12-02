import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_price_text.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';

import '../../models/special_order_quotation_model.dart';
import '../../models/special_order_request_model.dart';
import '../providers/special_orders_provider.dart';
import '../widgets/special_orders_ui_components.dart';
import 'special_checkout_screen.dart';
import 'special_order_create_screen.dart';

String _formatSpecialOrdersDate(String rawDate, AppLanguage currentLang) {
  if (rawDate.isEmpty) return rawDate;
  final dt = DateTime.tryParse(rawDate);
  if (dt == null) return rawDate;

  final localDt = dt.toLocal();
  final monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final monthsAr = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  final day = localDt.day;
  final month = (currentLang == AppLanguage.ar)
      ? monthsAr[localDt.month - 1]
      : monthsEn[localDt.month - 1];
  final year = localDt.year;
  final hour = localDt.hour.toString().padLeft(2, '0');
  final minute = localDt.minute.toString().padLeft(2, '0');

  return '$day $month $year · $hour:$minute UTC';
}

class SpecialOrderQuotationScreen extends ConsumerStatefulWidget {
  final String requestId;
  final SpecialOrderRequestModel? request;

  const SpecialOrderQuotationScreen({
    super.key,
    required this.requestId,
    this.request,
  });

  @override
  ConsumerState<SpecialOrderQuotationScreen> createState() =>
      _SpecialOrderQuotationScreenState();
}

class _SpecialOrderQuotationScreenState
    extends ConsumerState<SpecialOrderQuotationScreen> {
  // Map of selected quotation itemId -> selected quantity
  final Map<String, int> _selectedQuantities = {};
  QuotationCalculationResultModel? _calculationResult;
  bool _isCalculating = false;
  bool _isAccepting = false;
  bool _isRejecting = false;
  String? _calculationError;

  @override
  void initState() {
    super.initState();
  }

  void _initializeSelection(SpecialOrderQuotationModel quotation) {
    if (_selectedQuantities.isNotEmpty) return;

    // Default: select all AVAILABLE products with their offered quantities
    for (final item in quotation.availableProducts) {
      _selectedQuantities[item.id] = item.offeredQuantity;
    }

    if (_selectedQuantities.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _triggerCalculation(quotation);
      });
    }
  }

  Future<void> _triggerCalculation(SpecialOrderQuotationModel quotation) async {
    if (_selectedQuantities.isEmpty || !quotation.isPublished) {
      setState(() {
        _calculationResult = null;
        _calculationError = null;
      });
      return;
    }

    setState(() {
      _isCalculating = true;
      _calculationError = null;
    });

    try {
      final itemsPayload = _selectedQuantities.entries
          .where((e) => e.value > 0)
          .map((e) => {'itemId': e.key, 'quantity': e.value})
          .toList();

      if (itemsPayload.isEmpty) {
        setState(() {
          _calculationResult = null;
          _isCalculating = false;
        });
        return;
      }

      final repository = ref.read(specialOrdersRepositoryProvider);
      final calc = await repository.calculateQuotation(
        requestId: widget.requestId,
        quotationId: quotation.id,
        version: quotation.version,
        items: itemsPayload,
      );

      if (!mounted) return;

      setState(() {
        _calculationResult = calc;
        _isCalculating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCalculating = false;
        if (e is DioException &&
            e.response?.data is Map &&
            (e.response?.data as Map)['code'] ==
                'SPECIAL_REQUEST_STATE_CONFLICT') {
          _calculationError =
              'Request status has changed. Please refresh to see the updated offer.';
        } else {
          _calculationError = e.toString();
        }
      });
    }
  }

  void _toggleItemSelection(
    SpecialOrderQuotationItemModel item,
    SpecialOrderQuotationModel quotation,
  ) {
    setState(() {
      if (_selectedQuantities.containsKey(item.id)) {
        _selectedQuantities.remove(item.id);
      } else {
        _selectedQuantities[item.id] = item.offeredQuantity;
      }
    });

    _triggerCalculation(quotation);
  }

  void _updateItemQuantity(
    SpecialOrderQuotationItemModel item,
    int newQty,
    SpecialOrderQuotationModel quotation,
  ) {
    if (newQty < 1 || newQty > item.offeredQuantity) return;
    setState(() {
      _selectedQuantities[item.id] = newQty;
    });
    _triggerCalculation(quotation);
  }

  Future<void> _handleAcceptQuotation(
    SpecialOrderQuotationModel quotation,
    AppStrings strings,
  ) async {
    final selectedItemsPayload = _selectedQuantities.entries
        .where((e) => e.value > 0)
        .map((e) => {'itemId': e.key, 'quantity': e.value})
        .toList();

    if (selectedItemsPayload.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.get('select_at_least_one_item')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.acceptQuotationConfirmTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.acceptQuotationConfirmDesc),
            SizedBox(height: 12.h(context)),
            if (_calculationResult != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${strings.totalAmount}:',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  AppPriceTextRow(
                    price: _calculationResult!.totalAmount,
                    currency: _calculationResult!.currency,
                    color: AppColors.primary,
                  ),
                ],
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.confirmAcceptance),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        _isAccepting = true;
      });

      try {
        final repository = ref.read(specialOrdersRepositoryProvider);
        await repository.acceptQuotation(
          requestId: widget.requestId,
          quotationId: quotation.id,
          version: quotation.version,
          items: selectedItemsPayload,
        );

        if (!mounted) return;

        ref.invalidate(specialOrderRequestDetailProvider(widget.requestId));
        ref.invalidate(specialOrderQuotationProvider(widget.requestId));
        ref.invalidate(mySpecialOrdersRequestsControllerProvider);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.quotationAcceptedSuccess),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isAccepting = false;
          });
        }
      }
    }
  }


  Future<void> _handleRejectQuotation(
    SpecialOrderQuotationModel quotation,
    AppStrings strings,
  ) async {
    final reasonController = TextEditingController();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.rejectQuotationConfirmTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.rejectQuotationConfirmDesc),
            SizedBox(height: 12.h(context)),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: strings.rejectionReasonOptional,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.badgeRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.confirmRejection),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        _isRejecting = true;
      });

      try {
        final repository = ref.read(specialOrdersRepositoryProvider);
        await repository.rejectQuotation(
          requestId: widget.requestId,
          quotationId: quotation.id,
          version: quotation.version,
          reason: reasonController.text.trim().isEmpty
              ? null
              : reasonController.text.trim(),
        );

        if (!mounted) return;

        ref.invalidate(specialOrderRequestDetailProvider(widget.requestId));
        ref.invalidate(specialOrderQuotationProvider(widget.requestId));
        ref.invalidate(mySpecialOrdersRequestsControllerProvider);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.quotationRejectedMsg),
            backgroundColor: Colors.orange,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      } finally {
        reasonController.dispose();
        if (mounted) {
          setState(() {
            _isRejecting = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final quotationAsync = ref.watch(
      specialOrderQuotationProvider(widget.requestId),
    );
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      appBar: AppBar(
        title: Text(strings.quotationDetails),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: quotationAsync.when(
          data: (quotation) {
            if (quotation == null) {
              return Center(child: Text(strings.noQuotationAvailable));
            }

            _initializeSelection(quotation);

            final isPublished = quotation.isPublished && !quotation.isExpired;
            final isAccepted = quotation.isAccepted;
            final isExpired = quotation.isExpired;

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.all(20.w(context)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Quotation Header Card
                        SpecialOrderSurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${strings.quotationVersionPrefix} ${quotation.version}',
                                    style: context.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  SpecialOrderStatusBadge(
                                    status: quotation.status,
                                  ),
                                ],
                              ),
                              SizedBox(height: 8.h(context)),
                              Text(
                                '${strings.sourcingTime}: ${quotation.sourcingDays} ${strings.daysLabel}',
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                              if (quotation.expiresAt != null) ...[
                                SizedBox(height: 4.h(context)),
                                Text(
                                  '${strings.expiresLabel}: ${_formatSpecialOrdersDate(quotation.expiresAt!, currentLang)}',
                                  style: context.textTheme.bodySmall?.copyWith(
                                    color: isExpired
                                        ? AppColors.badgeRed
                                        : (isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.lightTextSecondary),
                                    fontWeight: isExpired
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                              if (quotation.notes != null &&
                                  quotation.notes!.isNotEmpty) ...[
                                SizedBox(height: 10.h(context)),
                                Container(
                                  padding: EdgeInsets.all(10.w(context)),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkSurface
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(
                                      10.w(context),
                                    ),
                                  ),
                                  child: Text(
                                    quotation.notes!,
                                    style: context.textTheme.bodySmall,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        SizedBox(height: 20.h(context)),

                        // Available Products Section
                        if (quotation.availableProducts.isNotEmpty) ...[
                          Text(
                            strings.availableProducts,
                            style: context.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 10.h(context)),
                          ...quotation.availableProducts.map(
                            (item) => _buildQuotationProductTile(
                              context,
                              item,
                              quotation,
                              isPublished,
                              isDark,
                              strings,
                            ),
                          ),
                          SizedBox(height: 20.h(context)),
                        ],

                        // Suggested Products Section
                        if (quotation.suggestedProducts.isNotEmpty) ...[
                          Text(
                            strings.suggestedProducts,
                            style: context.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(height: 10.h(context)),
                          ...quotation.suggestedProducts.map(
                            (item) => _buildQuotationProductTile(
                              context,
                              item,
                              quotation,
                              isPublished,
                              isDark,
                              strings,
                            ),
                          ),
                          SizedBox(height: 20.h(context)),
                        ],

                        // Calculation Breakdown Card
                        if (_calculationError != null) ...[
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(12.w(context)),
                            decoration: BoxDecoration(
                              color: AppColors.badgeRed.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(
                                12.w(context),
                              ),
                            ),
                            child: Text(
                              _calculationError!,
                              style: context.textTheme.bodySmall?.copyWith(
                                color: AppColors.badgeRed,
                              ),
                            ),
                          ),
                          SizedBox(height: 12.h(context)),
                        ],

                        if (_isCalculating)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else if (_calculationResult != null || isAccepted) ...[
                          SpecialOrderSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.priceSummary,
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 12.h(context)),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      strings.productsSubtotal,
                                      style: context.textTheme.bodySmall,
                                    ),
                                    AppPriceTextRow(
                                      price: isAccepted
                                          ? (quotation.acceptance?.subtotal ??
                                                '0.000')
                                          : _calculationResult!.subtotal,
                                      currency: quotation.currency,
                                    ),
                                  ],
                                ),
                                SizedBox(height: 6.h(context)),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      strings.taxAmount,
                                      style: context.textTheme.bodySmall,
                                    ),
                                    AppPriceTextRow(
                                      price: isAccepted
                                          ? (quotation.acceptance?.taxAmount ??
                                                '0.000')
                                          : _calculationResult!.taxAmount,
                                      currency: quotation.currency,
                                    ),
                                  ],
                                ),
                                if ((isAccepted
                                            ? quotation.sourcingFee
                                            : _calculationResult!
                                                  .sourcingFee) !=
                                        '0' &&
                                    (isAccepted
                                            ? quotation.sourcingFee
                                            : _calculationResult!
                                                  .sourcingFee) !=
                                        '0.000') ...[
                                  SizedBox(height: 6.h(context)),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        strings.sourcingFee,
                                        style: context.textTheme.bodySmall,
                                      ),
                                      AppPriceTextRow(
                                        price: isAccepted
                                            ? (quotation
                                                      .acceptance
                                                      ?.sourcingFee ??
                                                  quotation.sourcingFee)
                                            : _calculationResult!.sourcingFee,
                                        currency: quotation.currency,
                                      ),
                                    ],
                                  ),
                                ],
                                const Divider(height: 20),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      strings.totalAmount,
                                      style: context.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    AppPriceTextRow(
                                      price: isAccepted
                                          ? (quotation
                                                    .acceptance
                                                    ?.totalAmount ??
                                                '0.000')
                                          : _calculationResult!.totalAmount,
                                      currency: quotation.currency,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Bottom Action Area
                if (isPublished) ...[
                  Container(
                    padding: EdgeInsets.all(20.w(context)),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCardBg : Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.badgeRed,
                                  side: const BorderSide(
                                    color: AppColors.badgeRed,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    vertical: 14.h(context),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      52.w(context),
                                    ),
                                  ),
                                ),
                                onPressed: _isRejecting
                                    ? null
                                    : () => _handleRejectQuotation(
                                        quotation,
                                        strings,
                                      ),
                                child: Text(
                                  strings.rejectOffer,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w(context)),
                            Expanded(
                              child: AppButton(
                                text: strings.acceptOffer,
                                backgroundColor: AppColors.mintTeal,
                                isLoading: _isAccepting,
                                onPressed: (_isAccepting || _isCalculating)
                                    ? null
                                    : () => _handleAcceptQuotation(
                                        quotation,
                                        strings,
                                      ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h(context)),
                        TextButton(
                          onPressed: () {
                            if (widget.request != null) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SpecialOrderCreateScreen(
                                    editingRequest: widget.request,
                                  ),
                                ),
                              );
                            }
                          },
                          child: Text(
                            strings.editAndResubmit,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (isAccepted) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20.w(context)),
                    color: isDark ? AppColors.darkCardBg : Colors.white,
                    child: AppButton(
                      text: strings.proceedToCheckout,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SpecialCheckoutScreen(
                              requestId: widget.requestId,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => AppErrorWidget(
            message: strings.failedToLoadQuotation,
            onRetry: () =>
                ref.invalidate(specialOrderQuotationProvider(widget.requestId)),
          ),
        ),
      ),
    );
  }

  Widget _buildQuotationProductTile(
    BuildContext context,
    SpecialOrderQuotationItemModel item,
    SpecialOrderQuotationModel quotation,
    bool isPublished,
    bool isDark,
    AppStrings strings,
  ) {
    final isSelected = _selectedQuantities.containsKey(item.id);
    final currentQty = _selectedQuantities[item.id] ?? item.offeredQuantity;

    return Container(
      margin: EdgeInsets.only(bottom: 10.h(context)),
      padding: EdgeInsets.all(14.w(context)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBg : AppColors.cardBg,
        borderRadius: BorderRadius.circular(14.w(context)),
        border: Border.all(
          color: isSelected
              ? AppColors.primary
              : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isPublished)
                Checkbox(
                  value: isSelected,
                  activeColor: AppColors.primary,
                  onChanged: (_) => _toggleItemSelection(item, quotation),
                ),
              if (item.hasImage) ...[
                QuotationItemImageView(
                  requestId: widget.requestId,
                  quotationId: quotation.id,
                  itemId: item.id,
                  width: 44,
                  height: 44,
                ),
                SizedBox(width: 10.w(context)),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (item.specifications != null &&
                        item.specifications!.isNotEmpty) ...[
                      SizedBox(height: 4.h(context)),
                      Text(
                        item.specifications!,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              AppPriceTextRow(
                price: item.unitPrice,
                currency: quotation.currency,
                color: AppColors.primary,
              ),
            ],
          ),
          if (isSelected && isPublished) ...[
            const Divider(),
            Row(
              children: [
                Text(
                  '${strings.selectedQuantityLabel} (${strings.offeredLabel}: ${item.offeredQuantity}):',
                  style: context.textTheme.bodySmall,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  onPressed: currentQty > 1
                      ? () =>
                            _updateItemQuantity(item, currentQty - 1, quotation)
                      : null,
                ),
                Text(
                  '$currentQty',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  onPressed: currentQty < item.offeredQuantity
                      ? () =>
                            _updateItemQuantity(item, currentQty + 1, quotation)
                      : null,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

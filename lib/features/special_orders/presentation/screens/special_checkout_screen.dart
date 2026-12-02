import 'dart:math';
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

import '../../../address/models/address_model.dart';
import '../../../address/presentation/screens/add_edit_address_screen.dart';
import '../../models/special_checkout_models.dart';
import '../providers/special_orders_provider.dart';
import '../widgets/special_orders_ui_components.dart';
import 'special_order_confirmation_result_screen.dart';

class SpecialCheckoutScreen extends ConsumerStatefulWidget {
  final String requestId;

  const SpecialCheckoutScreen({super.key, required this.requestId});

  @override
  ConsumerState<SpecialCheckoutScreen> createState() =>
      _SpecialCheckoutScreenState();
}

class _SpecialCheckoutScreenState extends ConsumerState<SpecialCheckoutScreen> {
  String _fulfillmentMethod = 'HOME_DELIVERY'; // HOME_DELIVERY or STORE_PICKUP
  String? _selectedAddressId;
  String? _selectedPickupLocationId;
  String? _selectedShippingMethodCode;
  String _selectedPaymentMethod = 'CASH_ON_FULFILLMENT';

  SpecialCheckoutPreviewModel? _previewModel;
  bool _isPreviewLoading = false;
  String? _previewError;
  int _previewSequence = 0;

  bool _isConfirming = false;
  late String _idempotencyKey;

  @override
  void initState() {
    super.initState();
    _idempotencyKey =
        'so_chk_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(100000)}';
  }

  void _triggerPreview(SpecialCheckoutContextModel contextModel) async {
    if (_fulfillmentMethod == 'HOME_DELIVERY' && _selectedAddressId == null) {
      return;
    }
    if (_fulfillmentMethod == 'STORE_PICKUP' &&
        _selectedPickupLocationId == null) {
      return;
    }

    final currentSeq = ++_previewSequence;

    setState(() {
      _previewModel = null;
      _isPreviewLoading = true;
      _previewError = null;
    });

    try {
      final fulfillmentMap = _fulfillmentMethod == 'HOME_DELIVERY'
          ? {
              'method': 'HOME_DELIVERY',
              'addressId': _selectedAddressId,
              if (_selectedShippingMethodCode != null &&
                  _selectedShippingMethodCode!.isNotEmpty)
                'shippingMethodCode': _selectedShippingMethodCode,
            }
          : {
              'method': 'STORE_PICKUP',
              'pickupLocationId': _selectedPickupLocationId,
            };

      final previewJson = <String, dynamic>{
        'acceptanceId': contextModel.acceptanceId,
        'fulfillment': fulfillmentMap,
        'paymentMethod': _selectedPaymentMethod,
      };

      final repository = ref.read(specialOrdersRepositoryProvider);
      final preview = await repository.previewCheckout(
        requestId: widget.requestId,
        previewJson: previewJson,
      );

      if (!mounted || currentSeq != _previewSequence) return;

      setState(() {
        _previewModel = preview;
        if (preview.selectedShippingMethod?.code != null) {
          _selectedShippingMethodCode = preview.selectedShippingMethod!.code;
        } else if (preview.shippingOptions.isNotEmpty) {
          _selectedShippingMethodCode = preview.shippingOptions.first.code;
        }
        _isPreviewLoading = false;
      });
    } catch (e) {
      if (!mounted || currentSeq != _previewSequence) return;
      setState(() {
        _isPreviewLoading = false;
        _previewError = e.toString();
      });
    }
  }

  Future<void> _handleConfirmCheckout(
    SpecialCheckoutContextModel contextModel,
    AppStrings strings,
  ) async {
    if (_isConfirming ||
        _previewModel == null ||
        _previewModel!.previewToken == null) {
      return;
    }

    setState(() {
      _isConfirming = true;
    });

    try {
      final fulfillmentMap = _fulfillmentMethod == 'HOME_DELIVERY'
          ? {
              'method': 'HOME_DELIVERY',
              'addressId': _selectedAddressId,
              if (_selectedShippingMethodCode != null &&
                  _selectedShippingMethodCode!.isNotEmpty)
                'shippingMethodCode': _selectedShippingMethodCode,
            }
          : {
              'method': 'STORE_PICKUP',
              'pickupLocationId': _selectedPickupLocationId,
            };

      final confirmJson = <String, dynamic>{
        'acceptanceId': contextModel.acceptanceId,
        'fulfillment': fulfillmentMap,
        'paymentMethod': _selectedPaymentMethod,
        'previewToken': _previewModel!.previewToken,
      };

      final repository = ref.read(specialOrdersRepositoryProvider);
      final confirmedOrder = await repository.confirmCheckout(
        requestId: widget.requestId,
        idempotencyKey: _idempotencyKey,
        confirmJson: confirmJson,
      );

      if (!mounted) return;

      ref.invalidate(mySpecialOrdersRequestsControllerProvider);
      ref.invalidate(myConfirmedSpecialOrdersControllerProvider);
      ref.invalidate(specialOrderRequestDetailProvider(widget.requestId));

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              SpecialOrderConfirmationResultScreen(order: confirmedOrder),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      // Ambiguous error recovery: check if order was created on backend
      try {
        final repository = ref.read(specialOrdersRepositoryProvider);
        final recoveredOrder = await repository.getConfirmedOrderForRequest(
          widget.requestId,
        );
        if (recoveredOrder != null && mounted) {
          ref.invalidate(mySpecialOrdersRequestsControllerProvider);
          ref.invalidate(myConfirmedSpecialOrdersControllerProvider);
          ref.invalidate(specialOrderRequestDetailProvider(widget.requestId));

          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) =>
                  SpecialOrderConfirmationResultScreen(order: recoveredOrder),
            ),
          );
          return;
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _isConfirming = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _handleAddNewAddress(
    SpecialCheckoutContextModel contextModel,
  ) async {
    final result = await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AddEditAddressScreen()));

    if (!mounted) return;
    ref.invalidate(specialCheckoutOptionsProvider(widget.requestId));

    if (result is AddressModel) {
      setState(() {
        _selectedAddressId = result.id;
      });
      _triggerPreview(contextModel);
    }
  }

  Future<void> _handleEditAddress(
    Map<String, dynamic> rawAddr,
    SpecialCheckoutContextModel contextModel,
  ) async {
    try {
      final addressModel = AddressModel.fromJson(rawAddr);
      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AddEditAddressScreen(addressToEdit: addressModel),
        ),
      );

      if (!mounted) return;
      ref.invalidate(specialCheckoutOptionsProvider(widget.requestId));

      if (result is AddressModel) {
        setState(() {
          _selectedAddressId = result.id;
        });
      }
      _triggerPreview(contextModel);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final checkoutContextAsync = ref.watch(
      specialCheckoutContextProvider(widget.requestId),
    );
    final checkoutOptionsAsync = ref.watch(
      specialCheckoutOptionsProvider(widget.requestId),
    );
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
          strings.specialCheckout,
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
          child: checkoutContextAsync.when(
            data: (checkoutContext) {
              if (checkoutContext == null) {
                return Center(child: Text(strings.failedToLoadSpecialOrders));
              }

              return checkoutOptionsAsync.when(
                data: (options) {
                  if (options == null) {
                    return Center(
                      child: Text(strings.failedToLoadSpecialOrders),
                    );
                  }

                  // Default address selection if null
                  if (_selectedAddressId == null &&
                      options.savedAddresses.isNotEmpty) {
                    final defaultAddr = options.savedAddresses.firstWhere(
                      (a) => a['isDefault'] == true,
                      orElse: () => options.savedAddresses.first,
                    );
                    _selectedAddressId = defaultAddr['id']?.toString();
                  }

                  // Default pickup location if null
                  if (_selectedPickupLocationId == null &&
                      options.eligiblePickupLocations.isNotEmpty) {
                    _selectedPickupLocationId =
                        options.eligiblePickupLocations.first.id;
                  }

                  // Combine payment terms from context and options
                  final allPaymentTerms = [
                    ...options.availablePaymentTerms,
                    ...checkoutContext.quotedPaymentTerms,
                  ];

                  // Deduplicate terms by method
                  final Map<String, SpecialCheckoutPaymentTermModel>
                  uniqueTerms = {};
                  for (final t in allPaymentTerms) {
                    uniqueTerms.putIfAbsent(t.method, () => t);
                  }

                  // Default selected payment method if needed
                  if (!uniqueTerms.containsKey(_selectedPaymentMethod) &&
                      uniqueTerms.isNotEmpty) {
                    _selectedPaymentMethod = uniqueTerms.keys.first;
                  }

                  // Initial preview trigger
                  if (_previewModel == null &&
                      !_isPreviewLoading &&
                      _previewError == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _triggerPreview(checkoutContext);
                    });
                  }

                  final canConfirm =
                      _previewModel != null &&
                      _previewModel!.previewToken != null &&
                      !_isPreviewLoading &&
                      !_isConfirming;

                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.all(16.w(context)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Accepted Quotation Summary Card
                              SpecialOrderSurfaceCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          strings.acceptedQuotation,
                                          style: context.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        const SpecialOrderStatusBadge(
                                          status: 'ACCEPTED',
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 6.h(context)),
                                    Text(
                                      '${strings.sOrders} #${checkoutContext.requestNumber} · v${checkoutContext.quotationVersion}',
                                      style: context.textTheme.bodySmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    SizedBox(height: 4.h(context)),
                                    Text(
                                      '${strings.sourcingTime}: ${checkoutContext.estimatedSourcingDays} ${strings.daysLabel}',
                                      style: context.textTheme.bodySmall
                                          ?.copyWith(
                                            color: isDark
                                                ? AppColors.darkTextSecondary
                                                : AppColors.lightTextSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: 14.h(context)),

                              // 2. Accepted Products List
                              if (checkoutContext.products.isNotEmpty) ...[
                                Text(
                                  strings.requestedItems,
                                  style: context.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 8.h(context)),
                                ...checkoutContext.products.map(
                                  (item) => SpecialOrderSurfaceCard(
                                    margin: EdgeInsets.only(
                                      bottom: 8.h(context),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (item.hasImage) ...[
                                          QuotationItemImageView(
                                            requestId:
                                                checkoutContext.requestId,
                                            quotationId:
                                                checkoutContext.quotationId,
                                            itemId: item.itemId,
                                            width: 44,
                                            height: 44,
                                          ),
                                          SizedBox(width: 10.w(context)),
                                        ] else ...[
                                          Container(
                                            width: 40.w(context),
                                            height: 40.w(context),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.08),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    10.w(context),
                                                  ),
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.name,
                                                style: context
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                              if (item.specifications != null &&
                                                  item
                                                      .specifications!
                                                      .isNotEmpty) ...[
                                                SizedBox(height: 2.h(context)),
                                                Text(
                                                  item.specifications!,
                                                  style: context
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '×${item.selectedQuantity}',
                                              style: context
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                            SizedBox(height: 2.h(context)),
                                            AppPriceTextRow(
                                              price: item.totalIncludingTax,
                                              currency:
                                                  checkoutContext.currency,
                                              color: AppColors.primary,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: 14.h(context)),
                              ],

                              // 3. Fulfillment Method Selection
                              Text(
                                strings.deliveryMethod,
                                style: context.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 8.h(context)),

                              Row(
                                children: [
                                  Expanded(
                                    child: ChoiceChip(
                                      label: Center(
                                        child: Text(
                                          strings.homeDelivery,
                                          style: TextStyle(
                                            color:
                                                _fulfillmentMethod ==
                                                    'HOME_DELIVERY'
                                                ? Colors.white
                                                : (isDark
                                                      ? Colors.white70
                                                      : Colors.black87),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      selected:
                                          _fulfillmentMethod == 'HOME_DELIVERY',
                                      selectedColor: AppColors.primary,
                                      backgroundColor: isDark
                                          ? AppColors.darkCardBg
                                          : Colors.white,
                                      onSelected:
                                          (_isConfirming || _isPreviewLoading)
                                          ? null
                                          : (selected) {
                                              if (selected) {
                                                setState(() {
                                                  _fulfillmentMethod =
                                                      'HOME_DELIVERY';
                                                });
                                                _triggerPreview(
                                                  checkoutContext,
                                                );
                                              }
                                            },
                                    ),
                                  ),
                                  if (options
                                      .eligiblePickupLocations
                                      .isNotEmpty) ...[
                                    SizedBox(width: 8.w(context)),
                                    Expanded(
                                      child: ChoiceChip(
                                        label: Center(
                                          child: Text(
                                            strings.storePickup,
                                            style: TextStyle(
                                              color:
                                                  _fulfillmentMethod ==
                                                      'STORE_PICKUP'
                                                  ? Colors.white
                                                  : (isDark
                                                        ? Colors.white70
                                                        : Colors.black87),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        selected:
                                            _fulfillmentMethod ==
                                            'STORE_PICKUP',
                                        selectedColor: AppColors.primary,
                                        backgroundColor: isDark
                                            ? AppColors.darkCardBg
                                            : Colors.white,
                                        onSelected:
                                            (_isConfirming || _isPreviewLoading)
                                            ? null
                                            : (selected) {
                                                if (selected) {
                                                  setState(() {
                                                    _fulfillmentMethod =
                                                        'STORE_PICKUP';
                                                  });
                                                  _triggerPreview(
                                                    checkoutContext,
                                                  );
                                                }
                                              },
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                              SizedBox(height: 12.h(context)),

                              // Address or Pickup Details
                              if (_fulfillmentMethod == 'HOME_DELIVERY') ...[
                                if (options.savedAddresses.isNotEmpty)
                                  ...options.savedAddresses.map((addr) {
                                    final id = addr['id']?.toString();
                                    final isSelected = id == _selectedAddressId;
                                    final street =
                                        addr['street']?.toString() ??
                                        addr['addressLine1']?.toString() ??
                                        strings.deliveryAddress;
                                    final city = addr['city']?.toString() ?? '';
                                    final country =
                                        addr['countryCode']?.toString() ??
                                        addr['country']?.toString() ??
                                        '';

                                    return SpecialOrderSurfaceCard(
                                      margin: EdgeInsets.only(
                                        bottom: 8.h(context),
                                      ),
                                      borderColor: isSelected
                                          ? AppColors.primary
                                          : null,
                                      onTap:
                                          (_isConfirming || _isPreviewLoading)
                                          ? null
                                          : () {
                                              setState(() {
                                                _selectedAddressId = id;
                                              });
                                              _triggerPreview(checkoutContext);
                                            },
                                      child: Row(
                                        children: [
                                          Icon(
                                            isSelected
                                                ? Icons.radio_button_checked
                                                : Icons.radio_button_off,
                                            color: isSelected
                                                ? AppColors.primary
                                                : Colors.grey,
                                            size: 20.sp(context),
                                          ),
                                          SizedBox(width: 10.w(context)),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  street,
                                                  style: context
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                ),
                                                if (city.isNotEmpty)
                                                  Text(
                                                    '$city · $country',
                                                    style: context
                                                        .textTheme
                                                        .bodySmall,
                                                  ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.edit_outlined,
                                              size: 18.sp(context),
                                              color: isDark
                                                  ? Colors.grey.shade400
                                                  : Colors.grey.shade600,
                                            ),
                                            onPressed:
                                                (_isConfirming ||
                                                    _isPreviewLoading)
                                                ? null
                                                : () => _handleEditAddress(
                                                    addr is Map<String, dynamic>
                                                        ? addr
                                                        : <String, dynamic>{},
                                                    checkoutContext,
                                                  ),
                                          ),
                                        ],
                                      ),
                                    );
                                  })
                                else
                                  SpecialOrderSurfaceCard(
                                    child: Text(strings.noAddressesFound),
                                  ),

                                SizedBox(height: 6.h(context)),
                                OutlinedButton.icon(
                                  onPressed:
                                      (_isConfirming || _isPreviewLoading)
                                      ? null
                                      : () => _handleAddNewAddress(
                                          checkoutContext,
                                        ),
                                  icon: Icon(Icons.add, size: 16.sp(context)),
                                  label: Text(strings.addNewAddress),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(
                                      color: AppColors.primary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        12.w(context),
                                      ),
                                    ),
                                  ),
                                ),

                                // Shipping Options Selector (when multiple available)
                                if (_previewModel != null &&
                                    _previewModel!
                                        .shippingOptions
                                        .isNotEmpty) ...[
                                  SizedBox(height: 12.h(context)),
                                  Text(
                                    strings.get('shipping_option'),
                                    style: context.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 6.h(context)),
                                  ..._previewModel!.shippingOptions.map((opt) {
                                    final isSelected =
                                        opt.code == _selectedShippingMethodCode;

                                    return SpecialOrderSurfaceCard(
                                      margin: EdgeInsets.only(
                                        bottom: 6.h(context),
                                      ),
                                      borderColor: isSelected
                                          ? AppColors.primary
                                          : null,
                                      onTap:
                                          (_isConfirming || _isPreviewLoading)
                                          ? null
                                          : () {
                                              setState(() {
                                                _selectedShippingMethodCode =
                                                    opt.code;
                                              });
                                              _triggerPreview(checkoutContext);
                                            },
                                      child: Row(
                                        children: [
                                          Icon(
                                            isSelected
                                                ? Icons.radio_button_checked
                                                : Icons.radio_button_off,
                                            color: isSelected
                                                ? AppColors.primary
                                                : Colors.grey,
                                            size: 20.sp(context),
                                          ),
                                          SizedBox(width: 10.w(context)),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  opt.name,
                                                  style: context
                                                      .textTheme
                                                      .bodyMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                ),
                                                if (opt.deliveryEstimate !=
                                                    null)
                                                  Text(
                                                    opt.deliveryEstimate!,
                                                    style: context
                                                        .textTheme
                                                        .bodySmall,
                                                  ),
                                              ],
                                            ),
                                          ),
                                          AppPriceTextRow(
                                            price:
                                                opt.shippingTotalIncludingTax,
                                            currency: _previewModel!
                                                .financials
                                                .currency,
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ] else ...[
                                ...options.eligiblePickupLocations.map((loc) {
                                  final isSelected =
                                      loc.id == _selectedPickupLocationId;

                                  return SpecialOrderSurfaceCard(
                                    margin: EdgeInsets.only(
                                      bottom: 8.h(context),
                                    ),
                                    borderColor: isSelected
                                        ? AppColors.primary
                                        : null,
                                    onTap: (_isConfirming || _isPreviewLoading)
                                        ? null
                                        : () {
                                            setState(() {
                                              _selectedPickupLocationId =
                                                  loc.id;
                                            });
                                            _triggerPreview(checkoutContext);
                                          },
                                    child: Row(
                                      children: [
                                        Icon(
                                          isSelected
                                              ? Icons.radio_button_checked
                                              : Icons.radio_button_off,
                                          color: isSelected
                                              ? AppColors.primary
                                              : Colors.grey,
                                          size: 20.sp(context),
                                        ),
                                        SizedBox(width: 10.w(context)),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                loc.name,
                                                style: context
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                              if (loc.address != null)
                                                Text(
                                                  loc.address!,
                                                  style: context
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],

                              SizedBox(height: 16.h(context)),

                              // 4. Payment Method Selection
                              Text(
                                strings.get('payment_method'),
                                style: context.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 8.h(context)),

                              ...uniqueTerms.values.map((term) {
                                final isSelected =
                                    term.method == _selectedPaymentMethod;

                                return SpecialOrderSurfaceCard(
                                  margin: EdgeInsets.only(bottom: 8.h(context)),
                                  borderColor: isSelected
                                      ? AppColors.primary
                                      : null,
                                  onTap: (_isConfirming || _isPreviewLoading)
                                      ? null
                                      : () {
                                          setState(() {
                                            _selectedPaymentMethod =
                                                term.method;
                                          });
                                          _triggerPreview(checkoutContext);
                                        },
                                  child: Row(
                                    children: [
                                      Icon(
                                        isSelected
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_off,
                                        color: isSelected
                                            ? AppColors.primary
                                            : Colors.grey,
                                        size: 20.sp(context),
                                      ),
                                      SizedBox(width: 10.w(context)),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              term.method ==
                                                      'CASH_ON_FULFILLMENT'
                                                  ? strings.payableOnFulfillment
                                                  : term.method,
                                              style: context
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                            if (term.initialPaymentAmount !=
                                                null) ...[
                                              SizedBox(height: 2.h(context)),
                                              Text(
                                                '${strings.depositPaid}: ${term.initialPaymentAmount} · ${strings.remainingBalance}: ${term.remainingBalance ?? "0.000"}',
                                                style:
                                                    context.textTheme.bodySmall,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),

                              SizedBox(height: 16.h(context)),

                              // 5. Financial Breakdown Summary (Preview or Accepted)
                              if (_isPreviewLoading)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16.0),
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else if (_previewError != null)
                                SpecialOrderSurfaceCard(
                                  borderColor: AppColors.badgeRed,
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        color: AppColors.badgeRed,
                                      ),
                                      SizedBox(width: 8.w(context)),
                                      Expanded(
                                        child: Text(
                                          strings.failedToLoadSpecialOrders,
                                          style: context.textTheme.bodySmall
                                              ?.copyWith(
                                                color: AppColors.badgeRed,
                                              ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            _triggerPreview(checkoutContext),
                                        child: Text(strings.retry),
                                      ),
                                    ],
                                  ),
                                )
                              else if (_previewModel != null) ...[
                                SpecialOrderSurfaceCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.priceSummary,
                                        style: context.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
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
                                            price: _previewModel!
                                                .financials
                                                .productsTotalIncludingTax,
                                            currency: _previewModel!
                                                .financials
                                                .currency,
                                            color: context.textTheme.bodySmall?.color,
                                          ),
                                        ],
                                      ),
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
                                            price: _previewModel!
                                                .financials
                                                .sourcingFeeTotalIncludingTax,
                                            currency: _previewModel!
                                                .financials
                                                .currency,color: context.textTheme.bodySmall?.color,
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 6.h(context)),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            strings.shippingLabel,
                                            style: context.textTheme.bodySmall,
                                          ),
                                          AppPriceTextRow(
                                            price: _previewModel!
                                                .financials
                                                .shippingTotalIncludingTax,
                                            currency: _previewModel!
                                                .financials
                                                .currency,
                                            color: context.textTheme.bodySmall?.color,
                                          ),
                                        ],
                                      ),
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
                                            price: _previewModel!
                                                .financials
                                                .grandTotal,
                                            currency: _previewModel!
                                                .financials
                                                .currency,
                                            // color: AppColors.primary,
                                            isLarge: true,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ] else if (checkoutContext.acceptedFinancials !=
                                  null) ...[
                                SpecialOrderSurfaceCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.priceSummary,
                                        style: context.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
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
                                            price: checkoutContext
                                                .acceptedFinancials!
                                                .productsTotalIncludingTax,
                                            currency: checkoutContext.currency,
                                            color: context.textTheme.bodySmall?.color,
                                          ),
                                        ],
                                      ),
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
                                            price: checkoutContext
                                                .acceptedFinancials!
                                                .sourcingFeeTotalIncludingTax,
                                            currency: checkoutContext.currency,
                                            color: context.textTheme.bodySmall?.color,
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 20),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '${strings.totalAmount} (${strings.get('before_shipping')})',
                                            style: context.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          AppPriceTextRow(
                                            price: checkoutContext
                                                .acceptedFinancials!
                                                .totalBeforeShipping,
                                            currency: checkoutContext.currency,
                                            color: AppColors.primary,
                                            isLarge: true,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              SizedBox(height: 24.h(context)),
                            ],
                          ),
                        ),
                      ),

                      // Sticky Bottom Confirm Button
                      Container(
                        padding: EdgeInsets.all(16.w(context)),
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
                        child: SafeArea(
                          top: false,
                          child: AppButton(
                            text: strings.confirmSpecialOrder,
                            isLoading: _isConfirming,
                            onPressed: canConfirm
                                ? () => _handleConfirmCheckout(
                                    checkoutContext,
                                    strings,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => AppErrorWidget(
                  message: strings.failedToLoadSpecialOrders,
                  onRetry: () => ref.invalidate(
                    specialCheckoutOptionsProvider(widget.requestId),
                  ),
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => AppErrorWidget(
              message: strings.failedToLoadSpecialOrders,
              onRetry: () => ref.invalidate(
                specialCheckoutContextProvider(widget.requestId),
              ),
            ),
          ),
        ),
    );
  }
}

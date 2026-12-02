import 'package:dio/dio.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce/features/address/presentation/providers/shopping_destination_provider.dart';
import 'package:ecommerce/features/address/presentation/screens/addresses_screen.dart';
import 'package:ecommerce/features/address/models/address_model.dart';
import 'package:ecommerce/features/cart/models/cart_model.dart';
import 'package:ecommerce/features/product/data/product_repository.dart';
import 'package:ecommerce/features/product/presentation/screens/product_details_screen.dart';
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/config/app_environment.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/app_date_utils.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';
import 'package:ecommerce/features/auth/presentation/screens/login_screen.dart';
import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/promotion_model.dart';
import '../../data/models/promotion_preview_models.dart';
import '../providers/promotions_provider.dart';
import '../widgets/promotion_template_badge.dart';

class PromotionDetailScreen extends ConsumerStatefulWidget {
  final String promotionId;

  const PromotionDetailScreen({super.key, required this.promotionId});

  @override
  ConsumerState<PromotionDetailScreen> createState() =>
      _PromotionDetailScreenState();
}

class _PromotionDetailScreenState extends ConsumerState<PromotionDetailScreen> {
  bool _isAdding = false;
  bool _completed = false;
  String? _mutationFailure;
  ({OfferPreviewKey preview, String key})? _operation;
  final Map<String, String> _selectedVariants = {};
  final Map<String, int> _quantityTargets = {};
  String? _selectedGiftKey;
  String? _selectedGiftVariantId;
  bool _consentToPaidRewards = false;

  Future<void> _chooseDestination(AddressModel? address) async {
    final scope = ref.read(shoppingScopeProvider);
    final chosen = await Navigator.of(context).push<AddressModel>(
      MaterialPageRoute(
        builder: (_) =>
            AddressesScreen(isSelectMode: true, selectedAddressId: address?.id),
      ),
    );
    if (!mounted ||
        chosen == null ||
        ref.read(shoppingScopeProvider) != scope) {
      return;
    }
    try {
      await ref.read(addressProvider.future);
    } catch (_) {
      return; // The address provider exposes the failed refresh and retry action.
    }
    if (mounted && ref.read(shoppingScopeProvider) == scope) {
      ref.read(shoppingAddressSelectionProvider.notifier).select(chosen.id);
    }
  }

  Future<void> _openProduct(
    String productId,
    String? variantId,
    AppStrings strings,
  ) async {
    if (productId.isEmpty) return;
    final scope = ref.read(shoppingScopeProvider);
    try {
      final product = await ProductRepository(
        ref.read(dioClientProvider),
      ).getProductDetails(productId);
      if (!mounted || ref.read(shoppingScopeProvider) != scope) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProductDetailsScreen(
            product: product,
            initialVariantId: variantId,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.get('promotion_product_load_failed'))),
        );
      }
    }
  }

  void _logRequestError(String operation, Object? error) {
    if (kDebugMode && error != null) {
      debugPrint(
        'Promotion $operation: ${error.runtimeType} ${_errorCode(error) ?? ''}',
      );
    }
  }

  String? _errorCode(Object error) {
    if (error is! DioException) return null;
    final data = error.response?.data;
    if (data is Map && data['code'] is String) return data['code'] as String;
    return error.response?.statusCode == 401 ? 'AUTHENTICATION_REQUIRED' : null;
  }

  String _reasonLabel(String? code, AppStrings strings) => strings.get(
    switch (code) {
      'CONTEXT_REQUIRED' ||
      'DESTINATION_REQUIRED' => 'promotion_select_destination',
      'ADDRESS_NOT_FOUND' => 'promotion_invalid_address',
      'REWARD_STOCK_UNKNOWN' ||
      'FULFILLMENT_UNAVAILABLE' ||
      'INSUFFICIENT_STOCK' ||
      'INSUFFICIENT_INVENTORY' ||
      'REWARD_UNAVAILABLE' => 'promotion_stock_unavailable',
      'PROMOTION_NOT_FOUND' => 'promotion_expired',
      'AUTHENTICATION_REQUIRED' ||
      'UNAUTHORIZED' ||
      'FORBIDDEN' => 'promotion_sign_in',
      'PAID_REWARD_CONSENT_REQUIRED' => 'promotion_paid_reward_consent',
      'FINANCIAL_APPLICATION_UNAVAILABLE' => 'promotion_financial_unavailable',
      _ => 'offer_currently_unavailable',
    },
  );

  PromotionPreviewRequestModel _request(
    PromotionModel promo,
    String? addressId,
  ) {
    final payload = buildPromotionRequestPayload(
      promo,
      selectedVariants: _selectedVariants,
      selectedGiftKey: _selectedGiftKey,
      selectedGiftVariantId: _selectedGiftVariantId,
      consentToPaidRewards: _consentToPaidRewards,
    );
    return PromotionPreviewRequestModel(
      items: [
        for (final item in payload.items)
          PromotionPreviewItemRequest(
            variantId: item.variantId,
            quantity: _quantityTargets[item.variantId] ?? item.quantity,
          ),
      ],
      mixVariantIds: payload.mixVariantIds,
      selectedGift: payload.selectedGift,
      consentToPaidRewards: payload.consentToPaidRewards,
      shippingAddressId: addressId,
    );
  }

  Future<void> _handleAddOffer(
    OfferPreviewKey key, {
    bool retry = false,
  }) async {
    if (_isAdding) return;
    final scope = ref.read(shoppingScopeProvider);
    if (scope.user != key.user || scope.tenant != key.tenant) return;
    if (!retry) {
      final current = ref.read(offerPreviewProvider(key));
      final promoState = ref.read(promotionDetailProvider(key.promotionId));
      final promo = promoState.asData?.value;
      final address = ref.read(shoppingDestinationProvider);
      final cart = ref.read(cartProvider);
      if (current.isLoading ||
          current.hasError ||
          promoState.isLoading ||
          promo == null ||
          !promo.permitsAtomicOffer ||
          address == null ||
          !identical(address, key.address) ||
          cart.isLoading ||
          !identical(cart.asData?.value, key.cart)) {
        return;
      }
      final request = _request(promo, address.id);
      if (jsonEncode(request.toJson()) != key.payload ||
          current.value?.promotionId != key.promotionId ||
          current.value?.permitsAdd(request.groups) != true) {
        return;
      }
      _operation = (preview: key, key: const Uuid().v4());
    }
    final operation = _operation;
    if (operation == null || operation.preview != key) return;
    setState(() {
      _isAdding = true;
      _mutationFailure = null;
    });
    try {
      final request = PromotionPreviewRequestModel.fromJson(
        jsonDecode(operation.preview.payload) as Map<String, dynamic>,
      );
      final result = await ref
          .read(promotionsRepositoryProvider)
          .performCartPromotionAction(
            payload: request.toAddOfferJson(key.promotionId),
            idempotencyKey: operation.key,
          );
      if (!mounted || ref.read(shoppingScopeProvider) != scope) return;
      if (!result.success) {
        _rejectOffer(key, result.code);
        return;
      }
      final data = result.data;
      final current = ref.read(shoppingDestinationProvider);
      if (current?.id == request.shippingAddressId && current != null) {
        ref.read(shoppingAddressSelectionProvider.notifier).select(current.id);
      }
      setState(() {
        _operation = null;
        _completed = true;
      });
      ref.read(cartPricingDestinationProvider.notifier).record(key.address);
      try {
        if (data != null) {
          ref
              .read(cartProvider.notifier)
              .acceptPromotionResponse(CartModel.fromJson(data));
        }
      } finally {
        ref.invalidate(cartProvider);
      }
    } catch (error) {
      if (!mounted || ref.read(shoppingScopeProvider) != scope || _completed) {
        return;
      }
      final code = _errorCode(error);
      final status = error is DioException ? error.response?.statusCode : null;
      if (status != null &&
          status < 500 &&
          status != 408 &&
          code != 'CART_PROMOTION_RETRY') {
        _rejectOffer(key, code);
      }
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  void _rejectOffer(OfferPreviewKey key, String? code) {
    if (code == 'CART_PROMOTION_RETRY') return;
    setState(() {
      _operation = null;
      _mutationFailure = code ?? 'OFFER_NOT_APPLICABLE';
    });
    ref.invalidate(offerPreviewProvider(key));
    if (code == 'ADDRESS_NOT_FOUND') ref.invalidate(addressProvider);
    if (code == 'PROMOTION_NOT_FOUND') {
      ref.invalidate(promotionDetailProvider(key.promotionId));
    }
  }

  void _showLoginRequiredDialog(BuildContext context, AppStrings strings) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.get('promotion_sign_in')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
            child: Text(strings.login),
          ),
        ],
      ),
    );
  }

  String _getRoleLabel(String role, AppStrings strings) {
    switch (role) {
      case 'REQUIRED_PRODUCT':
        return strings.get('required_products');
      case 'FREE_REWARD':
        return strings.get('free_rewards');
      case 'DISCOUNTED_REWARD':
        return strings.get('discounted_products');
      case 'BUNDLE_COMPONENT':
        return strings.get('bundle_components');
      case 'ELIGIBLE_ALTERNATIVE':
      case 'SELECTABLE_GIFT':
        return strings.get('eligible_options');
      default:
        return strings.get('participating_products');
    }
  }

  @override
  Widget build(BuildContext context) {
    final promoAsync = ref.watch(promotionDetailProvider(widget.promotionId));
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scope = ref.watch(shoppingScopeProvider);
    final isLoggedIn = scope.user != null;
    final address = ref.watch(shoppingDestinationProvider);
    final addresses = isLoggedIn ? ref.watch(addressProvider) : null;
    final cart = isLoggedIn ? ref.watch(cartProvider) : null;
    if (isLoggedIn) {
      ref.listen(
        cartProvider,
        (_, result) => _logRequestError('cart', result.error),
      );
      ref.listen(
        addressProvider,
        (_, result) => _logRequestError('address', result.error),
      );
    }
    ref.listen(shoppingScopeProvider, (before, after) {
      if (before == after) return;
      setState(() {
        _operation = null;
        _completed = false;
        _mutationFailure = null;
        _selectedVariants.clear();
        _quantityTargets.clear();
        _selectedGiftKey = null;
        _selectedGiftVariantId = null;
        _consentToPaidRewards = false;
      });
    });

    return PopScope(
      canPop: _operation == null,
      child: AppScaffold(
        appBar: AppBar(
          leading: Container(
            margin: EdgeInsets.all(8.w(context)),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurface
                  : Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.black12,
              ),
            ),
            child: const BackButton(),
          ),
          title: Text(
            strings.get('smart_offers'),
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: SafeArea(
          child: promoAsync.when(
            data: (promo) {
              if (promo == null) {
                return Center(child: Text(strings.get('promotion_expired')));
              }

              final title = promo.title(currentLang);
              final description = promo.description(currentLang);
              final campaignTitle = promo.campaignTitle(currentLang);
              final request = _request(promo, address?.id);
              final needsConfiguration =
                  request.items.isEmpty ||
                  (promo.qualification.kind == 'MIX_MATCH' &&
                      request.mixVariantIds == null) ||
                  (promo.reward.kind == 'SELECTED_GIFT' &&
                      request.selectedGift == null);
              final cartData = cart?.asData?.value;
              final previewKey =
                  scope.user != null &&
                      address != null &&
                      cartData != null &&
                      cart?.isLoading == false &&
                      !promoAsync.isLoading &&
                      promo.permitsAtomicOffer &&
                      !needsConfiguration
                  ? (
                      promotionId: promo.id,
                      tenant: scope.tenant,
                      user: scope.user!,
                      address: address,
                      cart: cartData as Object,
                      payload: jsonEncode(request.toJson()),
                    )
                  : null;
              final preview = previewKey == null
                  ? null
                  : ref.watch(offerPreviewProvider(previewKey));
              if (previewKey != null) {
                ref.listen(
                  offerPreviewProvider(previewKey),
                  (_, result) =>
                      _logRequestError('configuration preview', result.error),
                );
              }
              final previewData =
                  preview?.isLoading == false && preview?.hasError == false
                  ? preview?.asData?.value
                  : null;
              final totals = previewData?.selectedOfferTotals;
              final reason =
                  previewData?.action.reason ??
                  previewData?.reasons.firstOrNull ??
                  (preview?.hasError == true
                      ? _errorCode(preview!.error!)
                      : null);
              final needsDestination =
                  address == null ||
                  reason == 'CONTEXT_REQUIRED' ||
                  reason == 'DESTINATION_REQUIRED' ||
                  reason == 'ADDRESS_NOT_FOUND' ||
                  previewData?.reasons.contains('DESTINATION_REQUIRED') == true;
              final destinationLabel = addresses?.asData?.value.isEmpty == true
                  ? 'promotion_add_destination'
                  : 'promotion_select_destination';
              final pending = _operation;
              String buttonText;
              VoidCallback? buttonAction;
              if (_isAdding) {
                buttonText = strings.get('add_entire_offer_to_cart');
              } else if (pending != null) {
                buttonText = strings.get('promotion_retry_operation');
                buttonAction = () =>
                    _handleAddOffer(pending.preview, retry: true);
              } else if (_completed) {
                buttonText = strings.get('offer_added_success');
                buttonAction = () => Navigator.of(context).pop();
              } else if (!isLoggedIn || reason == 'AUTHENTICATION_REQUIRED') {
                buttonText = strings.get('promotion_sign_in');
                buttonAction = () => _showLoginRequiredDialog(context, strings);
              } else if (promo.shopping.action == 'CONTINUE_SHOPPING' ||
                  promo.shopping.action == 'VIEW_CART') {
                buttonText = strings.get(
                  promo.shopping.action == 'VIEW_CART'
                      ? 'view_cart'
                      : 'continue_shopping',
                );
                buttonAction = () => Navigator.of(context).pop();
              } else if (!promo.permitsAtomicOffer) {
                buttonText = _reasonLabel(
                  promo.shopping.atomicUnavailableReason,
                  strings,
                );
              } else if (needsConfiguration) {
                buttonText = strings.get('promotion_configure');
              } else if (addresses?.hasError == true ||
                  cart?.hasError == true) {
                buttonText = strings.get('promotion_retry_preview');
                buttonAction = () {
                  ref.invalidate(addressProvider);
                  ref.invalidate(cartProvider);
                };
              } else if (addresses?.isLoading == true ||
                  cart?.isLoading == true) {
                buttonText = strings.get('promotion_loading_preview');
              } else if (needsDestination) {
                buttonText = strings.get(destinationLabel);
                buttonAction = () => _chooseDestination(address);
              } else if (preview?.hasError == true) {
                buttonText = strings.get('promotion_retry_preview');
                buttonAction = () =>
                    ref.invalidate(offerPreviewProvider(previewKey!));
              } else if (previewData == null) {
                buttonText = strings.get('promotion_loading_preview');
              } else if (previewData.promotionId == promo.id &&
                  previewData.permitsAdd(request.groups)) {
                buttonText = strings.get('add_entire_offer_to_cart');
                buttonAction = () => _handleAddOffer(previewKey!);
              } else {
                buttonText = _reasonLabel(reason, strings);
              }

              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.all(16.w(context)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Promotion Hero Image Header
                          if (promo.imageUrl != null &&
                              promo.imageUrl!.isNotEmpty) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                16.w(context),
                              ),
                              child: CachedNetworkImage(
                                imageUrl: AppEnvironment.resolveImageUrl(
                                  promo.imageUrl!,
                                ),
                                width: double.infinity,
                                height: 180.h(context),
                                fit: BoxFit.cover,
                              ),
                            ),
                            SizedBox(height: 16.h(context)),
                          ],

                          // Main Details Surface Card
                          Container(
                            padding: EdgeInsets.all(16.w(context)),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkCardBg
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(
                                18.w(context),
                              ),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.black.withValues(alpha: 0.05),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    PromotionTemplateBadge(
                                      template: promo.template,
                                    ),
                                    if (campaignTitle != null &&
                                        campaignTitle.isNotEmpty)
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8.w(context),
                                          vertical: 3.h(context),
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.peach.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            6.w(context),
                                          ),
                                        ),
                                        child: Text(
                                          campaignTitle,
                                          style: context.textTheme.labelSmall
                                              ?.copyWith(
                                                color: AppColors.peach,
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ),
                                  ],
                                ),
                                SizedBox(height: 12.h(context)),

                                Text(
                                  title,
                                  style: context.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                if (description != null &&
                                    description.isNotEmpty) ...[
                                  SizedBox(height: 8.h(context)),
                                  Text(
                                    description,
                                    style: context.textTheme.bodyMedium
                                        ?.copyWith(
                                          color: isDark
                                              ? AppColors.darkTextSecondary
                                              : AppColors.lightTextSecondary,
                                          height: 1.4,
                                        ),
                                  ),
                                ],

                                if (isLoggedIn &&
                                    promo.shopping.atomicOfferSupported)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(
                                      Icons.location_on_outlined,
                                    ),
                                    title: Text(
                                      strings.get('promotion_deliver_to'),
                                    ),
                                    subtitle: Text(
                                      address == null
                                          ? strings.get(
                                              'promotion_destination_explanation',
                                            )
                                          : [
                                                  address.label ??
                                                      address.addressLine1,
                                                  address.city,
                                                ]
                                                .where(
                                                  (part) => part.isNotEmpty,
                                                )
                                                .join(' · '),
                                    ),
                                    trailing: TextButton(
                                      onPressed: _isAdding || pending != null
                                          ? null
                                          : () => _chooseDestination(address),
                                      child: Text(
                                        address == null
                                            ? strings.get(destinationLabel)
                                            : strings.changeBtn,
                                      ),
                                    ),
                                  ),
                                if (totals != null) ...[
                                  for (final entry in {
                                    'promotion_original_amount':
                                        totals.beforePromotionAmount,
                                    'promotion_adjusted_amount':
                                        totals.adjustedMerchandiseAmount,
                                    'promotion_savings_amount':
                                        totals.savingsAmount,
                                  }.entries)
                                    if (entry.value != null)
                                      Text(
                                        '${strings.get(entry.key)} · ${entry.value} ${previewData!.currency}',
                                      ),
                                ],
                                for (final reward
                                    in previewData?.rewards ??
                                        const <PromotionPreviewRewardModel>[])
                                  if (reward.charge != null)
                                    Text(
                                      '${strings.get('promotion_reward_charge')} · ${reward.charge} ${previewData!.currency}',
                                    ),
                                if (previewData != null)
                                  Text(
                                    strings.get(
                                      previewData.action.reason ==
                                              'GIFT_TAX_CONSENT_REQUIRED'
                                          ? 'promotion_gift_tax_review'
                                          : 'promotion_tax_shipping_checkout',
                                    ),
                                  ),
                                if (promo.selectionGroups.any(
                                  (group) => group.role == 'DISCOUNTED_REWARD',
                                ))
                                  CheckboxListTile(
                                    value: _consentToPaidRewards,
                                    title: Text(
                                      strings.get(
                                        'promotion_paid_reward_consent',
                                      ),
                                    ),
                                    onChanged: _isAdding || pending != null
                                        ? null
                                        : (value) => setState(
                                            () => _consentToPaidRewards =
                                                value ?? false,
                                          ),
                                  ),

                                SizedBox(height: 14.h(context)),
                                Divider(
                                  height: 1.h(context),
                                  color: Colors.grey.withValues(alpha: 0.15),
                                ),
                                SizedBox(height: 12.h(context)),

                                Row(
                                  children: [
                                    Icon(
                                      Icons.schedule_outlined,
                                      size: 16.sp(context),
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(width: 8.w(context)),
                                    Text(
                                      promo.endsAt != null
                                          ? strings
                                                .get('valid_until')
                                                .replaceAll(
                                                  '{date}',
                                                  AppDateUtils.formatDate(
                                                    promo.endsAt!,
                                                    format: 'dd MMM yyyy',
                                                    isArabic:
                                                        currentLang ==
                                                        AppLanguage.ar,
                                                  ),
                                                )
                                          : strings.get('special_offer'),
                                      style: context.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 20.h(context)),

                          // Participating Products Section
                          if (promo.selectionGroups.isNotEmpty) ...[
                            Text(
                              strings.get('participating_products'),
                              style: context.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 10.h(context)),

                            ...promo.selectionGroups.map((group) {
                              final roleTitle = _getRoleLabel(
                                group.role,
                                strings,
                              );

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: 6.h(context),
                                      top: 4.h(context),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 6.w(context),
                                          height: 6.w(context),
                                          decoration: const BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        SizedBox(width: 6.w(context)),
                                        Text(
                                          roleTitle,
                                          style: context.textTheme.labelMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primary,
                                              ),
                                        ),
                                        if (group.quantity != null)
                                          Text(
                                            ' (${group.quantity}x)',
                                            style: context.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  ...group.products.map((prod) {
                                    final imgUrl =
                                        prod.preferredImageUrl != null &&
                                            prod.preferredImageUrl!.isNotEmpty
                                        ? AppEnvironment.resolveImageUrl(
                                            prod.preferredImageUrl!,
                                          )
                                        : null;

                                    final attrText = prod.variantAttributes
                                        .map((a) => '${a.name}: ${a.value}')
                                        .join(' · ');

                                    final options = prod.variantId == null
                                        ? ref.watch(
                                            promotionSelectorOptionsProvider((
                                              promotionId: promo.id,
                                              selectorKey: prod.selectorKey,
                                            )),
                                          )
                                        : null;
                                    final variants =
                                        options?.asData?.value ??
                                        const <SelectorVariantItemModel>[];
                                    final selectedVariant = variants
                                        .where(
                                          (variant) =>
                                              variant.variantId ==
                                              _selectedVariants[prod
                                                  .selectorKey],
                                        )
                                        .firstOrNull;
                                    final catalogAmount =
                                        selectedVariant
                                            ?.catalogPricing
                                            ?.currentUnitAmount ??
                                        prod.catalogPricing?.currentUnitAmount;
                                    final catalogCurrency =
                                        selectedVariant
                                            ?.catalogPricing
                                            ?.currency ??
                                        prod.catalogPricing?.currency ??
                                        promo.currency;
                                    final isSelectableGift =
                                        group.role == 'SELECTABLE_GIFT';
                                    final isSelectedGift =
                                        _selectedGiftVariantId != null &&
                                        _selectedGiftKey == prod.selectorKey &&
                                        _selectedGiftVariantId ==
                                            (prod.variantId ??
                                                selectedVariant?.variantId);

                                    return Container(
                                      margin: EdgeInsets.only(
                                        bottom: 10.h(context),
                                      ),
                                      padding: EdgeInsets.all(12.w(context)),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkCardBg
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(
                                          14.w(context),
                                        ),
                                        border: Border.all(
                                          color: isSelectedGift
                                              ? AppColors.primary
                                              : isDark
                                              ? Colors.white10
                                              : Colors.black12,
                                          width: isSelectedGift ? 2 : 1,
                                        ),
                                      ),
                                      child: InkWell(
                                        onTap: prod.productId.isEmpty
                                            ? null
                                            : () => _openProduct(
                                                prod.productId,
                                                prod.variantId,
                                                strings,
                                              ),
                                        child: Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    10.w(context),
                                                  ),
                                              child: imgUrl != null
                                                  ? CachedNetworkImage(
                                                      imageUrl: imgUrl,
                                                      width: 52.w(context),
                                                      height: 52.w(context),
                                                      fit: BoxFit.cover,
                                                    )
                                                  : Container(
                                                      width: 52.w(context),
                                                      height: 52.w(context),
                                                      color: AppColors.primary
                                                          .withValues(
                                                            alpha: 0.1,
                                                          ),
                                                      child: Icon(
                                                        Icons
                                                            .local_offer_outlined,
                                                        color:
                                                            AppColors.primary,
                                                      ),
                                                    ),
                                            ),
                                            SizedBox(width: 12.w(context)),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    prod.name,
                                                    style: context
                                                        .textTheme
                                                        .titleSmall
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                  ),
                                                  if (catalogAmount != null)
                                                    Text(
                                                      '$catalogAmount $catalogCurrency',
                                                    ),
                                                  if (selectedVariant != null)
                                                    TextButton(
                                                      onPressed: () =>
                                                          _openProduct(
                                                            selectedVariant
                                                                .productId,
                                                            selectedVariant
                                                                .variantId,
                                                            strings,
                                                          ),
                                                      child: Text(
                                                        strings.get(
                                                          'promotion_view_product',
                                                        ),
                                                      ),
                                                    ),
                                                  if (options?.hasError == true)
                                                    TextButton(
                                                      onPressed:
                                                          () => ref.invalidate(
                                                            promotionSelectorOptionsProvider((
                                                              promotionId:
                                                                  promo.id,
                                                              selectorKey: prod
                                                                  .selectorKey,
                                                            )),
                                                          ),
                                                      child: Text(
                                                        strings.get(
                                                          'promotion_retry_preview',
                                                        ),
                                                      ),
                                                    ),
                                                  if ((promo.shopping.action ==
                                                              'SELECT_QUANTITY'
                                                          ? prod.variantId ??
                                                                selectedVariant
                                                                    ?.variantId
                                                          : null)
                                                      case final String
                                                          variantId)
                                                    Row(
                                                      children: [
                                                        IconButton(
                                                          tooltip: strings.get(
                                                            'promotion_decrease_quantity',
                                                          ),
                                                          onPressed:
                                                              _isAdding ||
                                                                  pending !=
                                                                      null ||
                                                                  (_quantityTargets[variantId] ??
                                                                          1) <=
                                                                      1
                                                              ? null
                                                              : () => setState(() {
                                                                  _quantityTargets[variantId] =
                                                                      (_quantityTargets[variantId] ??
                                                                          1) -
                                                                      1;
                                                                }),
                                                          icon: const Icon(
                                                            Icons.remove,
                                                          ),
                                                        ),
                                                        Text(
                                                          '${_quantityTargets[variantId] ?? 1}',
                                                        ),
                                                        IconButton(
                                                          tooltip: strings.get(
                                                            'promotion_increase_quantity',
                                                          ),
                                                          onPressed:
                                                              _isAdding ||
                                                                  pending !=
                                                                      null ||
                                                                  (_quantityTargets[variantId] ??
                                                                          1) >=
                                                                      1000
                                                              ? null
                                                              : () => setState(() {
                                                                  _quantityTargets[variantId] =
                                                                      (_quantityTargets[variantId] ??
                                                                          1) +
                                                                      1;
                                                                }),
                                                          icon: const Icon(
                                                            Icons.add,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  if (attrText.isNotEmpty) ...[
                                                    SizedBox(
                                                      height: 2.h(context),
                                                    ),
                                                    Text(
                                                      attrText,
                                                      style: context
                                                          .textTheme
                                                          .labelSmall,
                                                    ),
                                                  ],
                                                  if (variants.isNotEmpty) ...[
                                                    SizedBox(
                                                      height: 6.h(context),
                                                    ),
                                                    DropdownButton<String>(
                                                      isExpanded: true,
                                                      value: selectedVariant
                                                          ?.variantId,
                                                      hint: Text(
                                                        strings.get(
                                                          'select_variant',
                                                        ),
                                                      ),
                                                      items: variants
                                                          .map(
                                                            (
                                                              variant,
                                                            ) => DropdownMenuItem<String>(
                                                              value: variant
                                                                  .variantId,
                                                              child: Text(
                                                                [
                                                                  if (variant
                                                                      .name
                                                                      .isNotEmpty)
                                                                    variant
                                                                        .name,
                                                                  ...variant
                                                                      .variantAttributes
                                                                      .map(
                                                                        (a) =>
                                                                            '${a.name}: ${a.value}',
                                                                      ),
                                                                  if (variant
                                                                          .catalogPricing
                                                                          ?.currentUnitAmount !=
                                                                      null)
                                                                    '${variant.catalogPricing!.currentUnitAmount} ${variant.catalogPricing!.currency}',
                                                                ].join(' · '),
                                                              ),
                                                            ),
                                                          )
                                                          .toList(),
                                                      onChanged:
                                                          _isAdding ||
                                                              pending != null
                                                          ? null
                                                          : (value) {
                                                              if (value ==
                                                                  null) {
                                                                return;
                                                              }
                                                              setState(() {
                                                                _selectedVariants[prod
                                                                        .selectorKey] =
                                                                    value;
                                                              });
                                                            },
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            if (group.role == 'FREE_REWARD')
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 8.w(context),
                                                  vertical: 3.h(context),
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.green,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        6.w(context),
                                                      ),
                                                ),
                                                child: Text(
                                                  strings.get(
                                                    'promotion_free_reward',
                                                  ),
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10.sp(context),
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            if (isSelectableGift)
                                              IconButton(
                                                tooltip: strings.get(
                                                  'choose_your_gift',
                                                ),
                                                icon: Icon(
                                                  isSelectedGift
                                                      ? Icons
                                                            .radio_button_checked
                                                      : Icons.radio_button_off,
                                                ),
                                                onPressed:
                                                    _isAdding ||
                                                        pending != null ||
                                                        (prod.variantId ==
                                                                null &&
                                                            selectedVariant ==
                                                                null)
                                                    ? null
                                                    : () => setState(() {
                                                        _selectedGiftKey =
                                                            prod.selectorKey;
                                                        _selectedGiftVariantId =
                                                            prod.variantId ??
                                                            selectedVariant!
                                                                .variantId;
                                                      }),
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              );
                            }),
                            SizedBox(height: 12.h(context)),
                          ],

                          if (_mutationFailure != null)
                            Text(_reasonLabel(_mutationFailure, strings)),
                          if (preview?.hasError == true)
                            Text(strings.get('promotion_preview_failed')),

                          // Reason banner (only if reason is explicitly present)
                          if (promo.eligibility.reason != null &&
                              promo.eligibility.reason!.isNotEmpty) ...[
                            Container(
                              padding: EdgeInsets.all(12.w(context)),
                              decoration: BoxDecoration(
                                color: AppColors.badgeRed.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(
                                  12.w(context),
                                ),
                                border: Border.all(
                                  color: AppColors.badgeRed.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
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
                                      promo.eligibility.reason!,
                                      style: context.textTheme.redLabelMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 16.h(context)),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Persistent Action Area
                  Container(
                    padding: EdgeInsets.all(16.w(context)),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCardBg : Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10.w(context),
                          offset: Offset(0, -5.h(context)),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      top: false,
                      child: AppButton(
                        text: buttonText,
                        isLoading: _isAdding,
                        onPressed: buttonAction,
                      ),
                    ),
                  ),
                ],
              );
            },
            loading: () => Column(
              children: [
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: AppButton(
                    text: strings.get('promotion_loading'),
                    onPressed: null,
                  ),
                ),
              ],
            ),
            error: (e, st) => AppErrorWidget(
              message: strings.get('promotion_expired'),
              onRetry: () =>
                  ref.invalidate(promotionDetailProvider(widget.promotionId)),
            ),
          ),
        ),
      ),
    );
  }
}

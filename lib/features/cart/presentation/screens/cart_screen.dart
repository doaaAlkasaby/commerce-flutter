import 'dart:convert';
import 'package:ecommerce/features/address/presentation/providers/shopping_destination_provider.dart';
import 'package:ecommerce/features/cart/models/cart_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/constants/app_assets.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/app_error_utils.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_empty_widget.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_unauth_widget.dart';
import 'package:ecommerce/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce/features/cart/presentation/widgets/cart_bottom_action_bar.dart';
import 'package:ecommerce/features/cart/presentation/widgets/cart_cross_sell_section.dart';
import 'package:ecommerce/features/cart/presentation/widgets/cart_delivery_notice_banner.dart';
import 'package:ecommerce/features/cart/presentation/widgets/cart_header_row.dart';
import 'package:ecommerce/features/cart/presentation/widgets/cart_items_list_view.dart';
import 'package:ecommerce/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce/features/promotions/presentation/widgets/cart_promotion_guidance_widget.dart';
import 'package:ecommerce/features/main_shell_screen.dart';
import 'package:ecommerce/features/product/data/product_repository.dart';
import 'package:ecommerce/features/product/presentation/screens/product_details_screen.dart';
import 'package:ecommerce/features/special_orders/presentation/widgets/special_orders_banner.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  Future<void> _navigateToDetails(
    WidgetRef ref,
    BuildContext context,
    String productId,
  ) async {
    try {
      final repo = ProductRepository(ref.read(dioClientProvider));
      final fullProduct = await repo.getProductDetails(productId);
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProductDetailsScreen(product: fullProduct),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppErrorUtils.extractErrorMessage(e))),
        );
      }
    }
  }

  Future<String> _rewardTitle(WidgetRef ref, String productId) async {
    final product = await ProductRepository(
      ref.read(dioClientProvider),
    ).getProductDetails(productId);
    return product.name;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(authTokenProvider);
    final isLoggedIn = token != null && token.isNotEmpty;
    final cartAsync = ref.watch(cartProvider);
    final destination = ref.watch(shoppingDestinationProvider);
    final pricedDestination = ref.watch(cartPricingDestinationProvider);
    final cartNeedsDestinationReview =
        pricedDestination != null &&
        (destination?.id != pricedDestination.id ||
            jsonEncode(destination?.toJson()) !=
                jsonEncode(pricedDestination.toJson()));
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tenant = ref.watch(tenantProvider);
    final currencyStr = tenant.currencySymbol.isNotEmpty
        ? tenant.currencySymbol
        : 'KWD';

    if (!isLoggedIn) {
      return AppUnauthWidget(
        screenTitle: strings.cart,
        description: strings.loginRequiredCartDesc,
      );
    }

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF8F4EE),
      body: SafeArea(
        child: cartAsync.when(
          data: (cart) {
            if (cart.items.isEmpty) {
              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20.w(context),
                      16.h(context),
                      20.w(context),
                      12.h(context),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          strings.cart,
                          style: context.textTheme.displayLarge,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: AppEmptyWidget(
                      title: strings.cartIsEmpty,
                      svgAsset: AppAssets.shoppingCartSVG,
                      actionText: strings.shopNow,
                      onActionPressed: () {
                        ref.read(navigationIndexProvider.notifier).setIndex(0);
                      },
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.w(context),
                      vertical: 12.h(context),
                    ),
                    child: const SpecialOrdersBanner(
                      bannerContext: SpecialOrdersBannerContext.cart,
                    ),
                  ),
                ],
              );
            }

            final totalItems = cart.itemCount;
            final uniqueProductsCount = cart.items.length;

            return Stack(
              children: [
                SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20.w(context),
                    16.h(context),
                    20.w(context),
                    140.h(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      CartHeaderRow(
                        totalItems: totalItems,
                        uniqueProductsCount: uniqueProductsCount,
                        strings: strings,
                        onClearCart: () async {
                          try {
                            await ref.read(cartProvider.notifier).clearCart();
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(strings.failedToClearCart),
                                ),
                              );
                            }
                          }
                        },
                      ),

                      SizedBox(height: 12.h(context)),
                      if (destination != null)
                        ListTile(
                          leading: const Icon(Icons.location_on_outlined),
                          title: Text(strings.get('promotion_deliver_to')),
                          subtitle: Text(
                            destination.label ?? destination.addressLine1,
                          ),
                          trailing: TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const CheckoutScreen(),
                              ),
                            ),
                            child: Text(strings.changeBtn),
                          ),
                        ),
                      CartPromotionGuidanceWidget(cart: cart),
                      SizedBox(height: 12.h(context)),

                      // Cart Items List
                      CartItemsListView(
                        items: cart.items,
                        currencyStr: currencyStr,
                        strings: strings,
                        isDark: isDark,
                        onNavigateToDetails: (productId) =>
                            _navigateToDetails(ref, context, productId),
                      ),

                      if (!cartNeedsDestinationReview)
                        for (final reward
                            in cart.promotionPricing?.lines ??
                                const <CartPromotionPricingLineModel>[])
                          if (reward.isDerivedReward)
                            _CartRewardTile(
                              key: ValueKey(reward.id),
                              loadTitle: reward.productId == null
                                  ? null
                                  : () => _rewardTitle(ref, reward.productId!),
                              quantity: reward.quantity,
                              originalAmount: reward.originalAmount,
                              payableAmount: reward.payableAmount,
                              currency: currencyStr,
                              strings: strings,
                              onTap: reward.productId == null
                                  ? null
                                  : () => _navigateToDetails(
                                      ref,
                                      context,
                                      reward.productId!,
                                    ),
                            ),
                      if (!cartNeedsDestinationReview)
                        if (cart.promotionPricing?.promotionDiscount
                            case final String savings
                            when (num.tryParse(savings) ?? 0) > 0)
                          Text(
                            '${strings.get('promotion_merchandise_discount')} · $savings $currencyStr',
                          ),

                      SizedBox(height: 10.h(context)),

                      if (cartNeedsDestinationReview)
                        Text(strings.get('promotion_destination_recheck')),

                      // Cross-Sell Carousel ("Complete Your Purchase")
                      CartCrossSellSection(
                        currencyStr: currencyStr,
                        strings: strings,
                        onNavigateToDetails: (productId) =>
                            _navigateToDetails(ref, context, productId),
                      ),

                      // Delivery Guarantee Banner
                      CartDeliveryNoticeBanner(
                        strings: strings,
                        isDark: isDark,
                      ),
                      SizedBox(height: 14.h(context)),

                      // Special Orders Banner
                      const SpecialOrdersBanner(
                        bannerContext: SpecialOrdersBannerContext.cart,
                      ),
                    ],
                  ),
                ),

                // Sticky Bottom Bar
                CartBottomActionBar(
                  cart: cart,
                  totalItems: totalItems,
                  currencyStr: currencyStr,
                  strings: strings,
                  isDark: isDark,
                  onCheckout: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                    );
                  },
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => AppErrorWidget(
            message: strings.failedToLoadCart,
            onRetry: () => ref.read(cartProvider.notifier).refreshCart(),
          ),
        ),
      ),
    );
  }
}

class _CartRewardTile extends StatefulWidget {
  final Future<String> Function()? loadTitle;
  final int quantity;
  final String? originalAmount;
  final String? payableAmount;
  final String currency;
  final AppStrings strings;
  final VoidCallback? onTap;

  const _CartRewardTile({
    super.key,
    this.loadTitle,
    required this.quantity,
    this.originalAmount,
    this.payableAmount,
    required this.currency,
    required this.strings,
    this.onTap,
  });

  @override
  State<_CartRewardTile> createState() => _CartRewardTileState();
}

class _CartRewardTileState extends State<_CartRewardTile> {
  late final _title = widget.loadTitle?.call();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _title,
    builder: (context, snapshot) => ListTile(
      leading: const Icon(Icons.card_giftcard_outlined),
      title: Text(snapshot.data ?? widget.strings.get('free_rewards')),
      subtitle: Text(
        '${widget.quantity} × ${widget.strings.get('free_rewards')}',
      ),
      trailing: widget.originalAmount == null && widget.payableAmount == null
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (widget.originalAmount != null &&
                    widget.originalAmount != widget.payableAmount)
                  Text(
                    '${widget.originalAmount} ${widget.currency}',
                    style: const TextStyle(
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                if (widget.payableAmount != null)
                  Text('${widget.payableAmount} ${widget.currency}'),
              ],
            ),
      onTap: widget.onTap,
    ),
  );
}

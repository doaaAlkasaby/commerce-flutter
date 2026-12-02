import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/constants/api_endpoints.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/section_header.dart';
import 'package:ecommerce/features/home/models/home_response_model.dart';
import 'package:ecommerce/features/home/presentation/widgets/product_card.dart';
import 'package:ecommerce/features/product/presentation/screens/product_list_screen.dart';

enum HomeSectionRange { all, firstOnly, remaining }

class HomeSectionsWidget extends ConsumerWidget {
  final AsyncValue<HomeResponseModel> homeDataAsync;
  final AppStrings strings;
  final HomeSectionRange range;

  const HomeSectionsWidget({
    super.key,
    required this.homeDataAsync,
    required this.strings,
    this.range = HomeSectionRange.all,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return homeDataAsync.when(
      data: (homeResponse) {
        final allSections = homeResponse.data.sections
            .where((section) => section.products.isNotEmpty)
            .toList();

        if (allSections.isEmpty) {
          return const SizedBox.shrink();
        }

        List<HomeSectionModel> targetSections;
        if (range == HomeSectionRange.firstOnly) {
          targetSections = [allSections.first];
        } else if (range == HomeSectionRange.remaining) {
          if (allSections.length <= 1) return const SizedBox.shrink();
          targetSections = allSections.sublist(1);
        } else {
          targetSections = allSections;
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: targetSections.length,
          itemBuilder: (context, sectionIndex) {
            final section = targetSections[sectionIndex];
            final productsList = section.products;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: section.title,
                  onSeeAll: () {
                    String endpoint = ApiEndpoints.products;
                    final seeAll = section.seeAll;
                    final targetType = seeAll?.targetType;
                    final target = seeAll?.target;

                    if (targetType == 'PRODUCT_LIST') {
                      if (target == 'BEST_SELLERS') {
                        endpoint = ApiEndpoints.productsBestSellers;
                      } else if (target == 'OFFERS' ||
                          target == 'SPECIAL_OFFERS') {
                        endpoint = ApiEndpoints.productsOffers;
                      } else if (target == 'NEW_ARRIVALS') {
                        endpoint = ApiEndpoints.productsNewArrivals;
                      }
                    } else if (targetType == 'COLLECTION' && target != null) {
                      endpoint = '/collections/$target/products';
                    } else if (targetType == 'CATEGORY' && target != null) {
                      endpoint = '/products?categoryId=$target';
                    } else if (targetType == 'BRAND' && target != null) {
                      endpoint = '/products?brandId=$target';
                    } else {
                      // Fallback based on section type
                      if (section.type == 'BEST_SELLERS') {
                        endpoint = ApiEndpoints.productsBestSellers;
                      } else if (section.type == 'SPECIAL_OFFERS') {
                        endpoint = ApiEndpoints.productsOffers;
                      } else if (section.type == 'NEW_ARRIVALS') {
                        endpoint = ApiEndpoints.productsNewArrivals;
                      }
                    }

                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProductListScreen(
                          title: section.title,
                          endpoint: endpoint,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 250.h(context),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: productsList.length,
                    itemBuilder: (context, productIndex) {
                      final ProductModel product = productsList[productIndex];
                      return Padding(
                        padding: EdgeInsets.only(right: 16.w(context)),
                        child: SizedBox(
                          width: 180.w(context),
                          child: ProductCard(
                            product: product,
                            onFavoriteTap: () {},
                            onAddTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${strings.addedToCart}: ${product.name}',
                                  ),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],
            );
          },
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, st) => const SizedBox.shrink(),
    );
  }
}

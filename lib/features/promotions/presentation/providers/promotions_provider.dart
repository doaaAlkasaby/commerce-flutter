import 'dart:convert';
import 'package:ecommerce/features/address/models/address_model.dart';
import '../../data/models/promotion_preview_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/features/auth/presentation/providers/user_provider.dart';
import '../../data/models/campaign_model.dart';
import '../../data/models/promotion_model.dart';
import '../../data/promotions_repository.dart';

final promotionsRepositoryProvider = Provider<PromotionsRepository>((ref) {
  final dio = ref.watch(dioClientProvider);
  return PromotionsRepository(dio);
});

const _sentinel = Object();

class PromotionsFilterState {
  final String? template;
  final String? campaignId;
  final String? search;

  const PromotionsFilterState({this.template, this.campaignId, this.search});

  PromotionsFilterState copyWith({
    Object? template = _sentinel,
    Object? campaignId = _sentinel,
    Object? search = _sentinel,
  }) {
    return PromotionsFilterState(
      template: template == _sentinel ? this.template : (template as String?),
      campaignId: campaignId == _sentinel
          ? this.campaignId
          : (campaignId as String?),
      search: search == _sentinel ? this.search : (search as String?),
    );
  }
}

class PromotionsFilterNotifier extends Notifier<PromotionsFilterState> {
  @override
  PromotionsFilterState build() => const PromotionsFilterState();

  void updateFilter(
    PromotionsFilterState Function(PromotionsFilterState state) update,
  ) {
    state = update(state);
  }

  void setFilter(PromotionsFilterState newState) {
    state = newState;
  }
}

final promotionsFilterProvider =
    NotifierProvider<PromotionsFilterNotifier, PromotionsFilterState>(
      PromotionsFilterNotifier.new,
    );

class PromotionsController extends AsyncNotifier<PaginatedPromotionsModel> {
  int _page = 1;
  bool _isLoadingMore = false;

  bool get isLoadingMore => _isLoadingMore;

  @override
  Future<PaginatedPromotionsModel> build() async {
    ref.watch(currentUserProvider);
    ref.watch(selectedTenantSlugProvider);
    ref.watch(sessionCoordinatorProvider);
    final filter = ref.watch(promotionsFilterProvider);

    _page = 1;
    final repo = ref.watch(promotionsRepositoryProvider);

    return repo.getPromotions(
      page: 1,
      limit: 20,
      template: filter.template,
      campaignId: filter.campaignId,
      search: filter.search,
    );
  }

  Future<void> loadNextPage() async {
    final current = state.value;
    if (current == null || _page >= current.totalPages || _isLoadingMore)
      return;

    final initialTenant = ref.read(selectedTenantSlugProvider);
    final initialUserId = ref.read(currentUserProvider).value?.id;

    _isLoadingMore = true;
    try {
      final nextPage = _page + 1;
      final filter = ref.read(promotionsFilterProvider);
      final repo = ref.read(promotionsRepositoryProvider);

      final newPageData = await repo.getPromotions(
        page: nextPage,
        limit: 20,
        template: filter.template,
        campaignId: filter.campaignId,
        search: filter.search,
      );

      // Verify tenant and user scope haven't changed during request
      if (ref.read(selectedTenantSlugProvider) != initialTenant ||
          ref.read(currentUserProvider).value?.id != initialUserId) {
        return;
      }

      _page = nextPage;
      state = AsyncValue.data(
        PaginatedPromotionsModel(
          items: [...current.items, ...newPageData.items],
          page: newPageData.page,
          limit: newPageData.limit,
          totalItems: newPageData.totalItems,
          totalPages: newPageData.totalPages,
        ),
      );
    } catch (_) {
      // Ignore pagination errors
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<void> refresh() async {
    _page = 1;
    ref.invalidateSelf();
    await future;
  }
}

final promotionsControllerProvider =
    AsyncNotifierProvider<PromotionsController, PaginatedPromotionsModel>(
      PromotionsController.new,
    );

final homePromotionsProvider = FutureProvider<HomePromotionsModel>((ref) async {
  ref.watch(selectedTenantSlugProvider);
  ref.watch(currentUserProvider);
  final repo = ref.watch(promotionsRepositoryProvider);
  return repo.getHomePromotions();
});

final promotionDetailProvider = FutureProvider.family<PromotionModel?, String>((
  ref,
  id,
) async {
  ref.watch(selectedTenantSlugProvider);
  ref.watch(currentUserProvider);
  final repo = ref.watch(promotionsRepositoryProvider);
  return repo.getPromotionById(id);
});

final campaignsControllerProvider = FutureProvider<PaginatedCampaignsModel>((
  ref,
) async {
  ref.watch(selectedTenantSlugProvider);
  ref.watch(currentUserProvider);
  final repo = ref.watch(promotionsRepositoryProvider);
  return repo.getCampaigns(page: 1, limit: 20);
});

final campaignDetailProvider = FutureProvider.family<CampaignModel?, String>((
  ref,
  id,
) async {
  ref.watch(selectedTenantSlugProvider);
  ref.watch(currentUserProvider);
  final repo = ref.watch(promotionsRepositoryProvider);
  return repo.getCampaignById(id);
});

final productPromotionsProvider =
    FutureProvider.family<
      List<PromotionModel>,
      ({String productId, String? variantId})
    >((ref, arg) async {
      ref.watch(selectedTenantSlugProvider);
      ref.watch(currentUserProvider);
      final repo = ref.watch(promotionsRepositoryProvider);
      return repo.getProductPromotions(arg.productId, variantId: arg.variantId);
    });

typedef OfferPreviewKey = ({
  String promotionId,
  String tenant,
  String user,
  AddressModel address,
  Object cart,
  String payload,
});

final offerPreviewProvider = FutureProvider.autoDispose
    .family<PromotionPreviewResponseModel, OfferPreviewKey>((ref, key) async {
      final repo = ref.watch(promotionsRepositoryProvider);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!ref.mounted) throw StateError('Obsolete offer preview');
      return repo.getPromotionPreview(
        promotionId: key.promotionId,
        request: PromotionPreviewRequestModel.fromJson(
          jsonDecode(key.payload) as Map<String, dynamic>,
        ),
      );
    }, retry: (_, _) => null);

final promotionSelectorOptionsProvider = FutureProvider.autoDispose
    .family<
      List<SelectorVariantItemModel>,
      ({String promotionId, String selectorKey})
    >((ref, key) async {
      ref.watch(selectedTenantSlugProvider);
      ref.watch(currentUserProvider);
      final repo = ref.watch(promotionsRepositoryProvider);
      final variants = <String, SelectorVariantItemModel>{};
      String? cursor;
      do {
        final page = await repo.getSelectorVariants(
          promotionId: key.promotionId,
          selectorKey: key.selectorKey,
          limit: 50,
          after: cursor,
        );
        if (!ref.mounted) return const [];
        for (final variant in page.items) {
          variants[variant.variantId] = variant;
        }
        cursor = page.nextCursor;
      } while (cursor != null && cursor.isNotEmpty);
      return variants.values.toList();
    });

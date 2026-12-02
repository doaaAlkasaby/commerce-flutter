import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/features/auth/presentation/providers/user_provider.dart';
import '../../models/address_model.dart';
import 'address_provider.dart';

final shoppingScopeProvider = Provider<({String? user, String tenant})>((ref) {
  final user = ref.watch(currentUserProvider);
  final token = ref.watch(authTokenProvider);
  return (
    user: token == null || token.isEmpty || user.isLoading
        ? null
        : user.value?.id,
    tenant: ref.watch(selectedTenantSlugProvider),
  );
});

final shoppingAddressSelectionProvider =
    NotifierProvider<ShoppingAddressSelection, String?>(
      ShoppingAddressSelection.new,
    );

class ShoppingAddressSelection extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(shoppingScopeProvider);
    return null;
  }

  void select(String id) {
    if (ref.read(shoppingScopeProvider).user != null &&
        ref.read(addressProvider).asData?.value.any((a) => a.id == id) ==
            true) {
      state = id;
    }
  }
}

AddressModel? resolveShoppingAddress(
  List<AddressModel> addresses,
  String? selected,
) {
  for (final address in addresses) {
    if (address.id.isNotEmpty && address.id == selected) return address;
  }
  for (final address in addresses) {
    if (address.id.isNotEmpty && address.isDefaultShipping) return address;
  }
  return null;
}

final shoppingDestinationProvider = Provider<AddressModel?>((ref) {
  if (ref.watch(shoppingScopeProvider).user == null) return null;
  final selected = ref.watch(shoppingAddressSelectionProvider);
  final addresses = ref.watch(addressProvider);
  if (addresses.isLoading || addresses.hasError) return null;
  return resolveShoppingAddress(addresses.asData?.value ?? const [], selected);
});

// The last address attached to a committed cart promotion response in this session.
final cartPricingDestinationProvider =
    NotifierProvider<CartPricingDestination, AddressModel?>(
      CartPricingDestination.new,
    );

class CartPricingDestination extends Notifier<AddressModel?> {
  @override
  AddressModel? build() {
    ref.watch(shoppingScopeProvider);
    return null;
  }

  void record(AddressModel address) => state = address;
}

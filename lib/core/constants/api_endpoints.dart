import 'package:ecommerce/core/config/app_environment.dart';

class ApiEndpoints {
  static String get baseUrl => AppEnvironment.baseUrl;

  // Storefront Bootstrap
  static const String storefront = '/storefront';
  static const String publicStorefrontTenants = '/storefront/tenants';

  // App settings
  static const String appSettings = '/app-settings';

  // Home
  static const String home = '/home';

  // Health & Ready
  static const String health = '/health';
  static const String ready = '/ready';

  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String verifyEmail = '/auth/verify-email';
  static const String resendVerification = '/auth/resend-verification';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String changePassword = '/auth/change-password';
  static const String logoutAll = '/auth/logout-all';

  // Users
  static const String usersMe = '/users/me';
  static String userStatus(String id) => '/users/$id/status';
  static const String adminTest = '/users/admin-test';
  static const String verifiedTest = '/users/verified-test';

  // Categories
  static const String categories = '/categories';
  static const String categoriesActive = '/categories/active';
  static String categoryById(String id) => '/categories/$id';
  static String categoryChildren(String id) => '/categories/$id/children';
  static String categoryStatus(String id) => '/categories/$id/status';
  static String categoryImage(String id) => '/categories/$id/image';

  // Brands
  static const String brands = '/brands';
  static const String brandsActive = '/brands/active';
  static String brandById(String id) => '/brands/$id';
  static String brandStatus(String id) => '/brands/$id/status';
  static String brandImage(String id) => '/brands/$id/image';

  // Products
  static const String products = '/products';
  static const String productsOffers = '/products/offers';
  static const String productsBestSellers = '/products/best-sellers';
  static const String productsNewArrivals = '/products/new-arrivals';
  static String productById(String id) => '/products/$id';
  static String productRecommendations(String id) =>
      '/products/$id/recommendations';
  static String productReviews(String id) => '/products/$id/reviews';
  static String productReviewsSummary(String id) =>
      '/products/$id/reviews/summary';
  static String productReviewById(String productId, String reviewId) =>
      '/products/$productId/reviews/$reviewId';

  // Wishlist
  static const String wishlist = '/wishlist';
  static const String wishlistItems = '/wishlist/items';
  static String wishlistByProduct(String productId) =>
      '/wishlist/items/$productId';
  static String wishlistCheck(String productId) => '/wishlist/check/$productId';

  // Countries
  static const String countries = '/countries';

  // Addresses
  static const String addresses = '/addresses';
  static String addressById(String id) => '/addresses/$id';
  static String addressDefaultShipping(String id) =>
      '/addresses/$id/default-shipping';
  static String addressDefaultBilling(String id) =>
      '/addresses/$id/default-billing';

  // Orders & Checkout
  static const String ordersMy = '/orders/my';
  static String orderMyById(String id) => '/orders/my/$id';
  static const String orders = '/orders';
  static String orderById(String id) => '/orders/$id';
  static String orderStatus(String id) => '/orders/$id/status';
  static const String checkout = '/checkout';
  static const String payments = '/payments';
  static String paymentById(String id) => '/payments/$id';
  static String paymentVerify(String id) => '/payments/$id/verify';
  static String paymentByOrderId(String orderId) => '/payments/order/$orderId';

  // Cart
  static const String cart = '/cart';
  static const String cartItems = '/cart/items';
  static String cartItemById(String variantId) => '/cart/items/$variantId';
  static const String cartRecommendations = '/cart/recommendations';

  // Devices
  static const String devices = '/devices';
  static String deviceDeactivate(String deviceId) =>
      '/devices/$deviceId/deactivate';
  static String deviceById(String deviceId) => '/devices/$deviceId';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationRead(String id) => '/notifications/$id/read';
  static String notificationById(String id) => '/notifications/$id';

  // Special Orders Customer Endpoints
  static const String specialOrdersMy = '/special-orders/my';
  static String specialOrderMyById(String id) => '/special-orders/my/$id';
  static String specialOrderMyCancel(String id) =>
      '/special-orders/my/$id/cancel';
  static String specialOrderMyAttachments(String id) =>
      '/special-orders/my/$id/attachments';
  static String specialOrderMyAttachmentById(
    String requestId,
    String attachmentId,
  ) => '/special-orders/my/$requestId/attachments/$attachmentId';
  static String specialOrderMyQuotation(String id) =>
      '/special-orders/my/$id/quotation';
  static String specialOrderMyQuotationCalculate(String id) =>
      '/special-orders/my/$id/quotation/calculate';
  static String specialOrderMyQuotationAccept(String id) =>
      '/special-orders/my/$id/quotation/accept';
  static String specialOrderMyQuotationReject(String id) =>
      '/special-orders/my/$id/quotation/reject';
  static String specialOrderMyQuotationImage(
    String requestId,
    String quotationId,
    String itemId,
  ) =>
      '/special-orders/my/$requestId/quotation/$quotationId/items/$itemId/image';
  static String specialOrderMyCheckout(String id) =>
      '/special-orders/my/$id/checkout';
  static String specialOrderMyCheckoutOptions(String id, {String? addressId}) {
    if (addressId != null && addressId.isNotEmpty) {
      return '/special-orders/my/$id/checkout/options?addressId=$addressId';
    }
    return '/special-orders/my/$id/checkout/options';
  }

  static String specialOrderMyCheckoutPreview(String id) =>
      '/special-orders/my/$id/checkout/preview';
  static String specialOrderMyCheckoutConfirm(String id) =>
      '/special-orders/my/$id/checkout/confirm';
  static const String specialOrdersMyOrders = '/special-orders/my/orders';
  static String specialOrderMyOrderById(String id) =>
      '/special-orders/my/orders/$id';
  static String specialOrderMyOrderForRequest(String id) =>
      '/special-orders/my/$id/order';
  static String specialOrderMyOrderPaymentDetails(String orderId) =>
      '/special-orders/my/orders/$orderId/payment';
  static String specialOrderMyOrderPaymentOptions(String orderId) =>
      '/special-orders/my/orders/$orderId/payment/options';
  static String specialOrderMyOrderPaymentAttempts(String orderId) =>
      '/special-orders/my/orders/$orderId/payment/attempts';
  static String specialOrderMyOrderPaymentAttempt(
    String orderId,
    String attemptId,
  ) => '/special-orders/my/orders/$orderId/payment/attempts/$attemptId';
  static String specialOrderMyOrderPaymentAttemptVerify(
    String orderId,
    String attemptId,
  ) => '/special-orders/my/orders/$orderId/payment/attempts/$attemptId/verify';

  // Promotions & Campaigns Customer Endpoints
  static const String promotions = '/promotions';
  static String promotionById(String id) => '/promotions/$id';
  static const String homePromotions = '/promotions/home';
  static const String campaigns = '/campaigns';
  static String campaignById(String id) => '/campaigns/$id';
  static String productPromotions(String productId, {String? variantId}) {
    if (variantId != null && variantId.isNotEmpty) {
      return '/products/$productId/promotions?variantId=$variantId';
    }
    return '/products/$productId/promotions';
  }
  static const String cartPromotions = '/cart/promotions';
}

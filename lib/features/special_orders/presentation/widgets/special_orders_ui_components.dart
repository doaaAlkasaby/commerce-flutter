import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecommerce/core/constants/api_endpoints.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/features/orders/presentation/widgets/order_progress_stepper.dart';

/// Reusable surface card container with soft rounded corners and light borders.
class SpecialOrderSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? bkgColor;

  const SpecialOrderSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.borderColor,
    this.bkgColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final card = Container(
      margin: margin,
      padding: padding ?? EdgeInsets.all(16.w(context)),
      decoration: BoxDecoration(
        color: bkgColor ?? (isDark ? AppColors.darkCardBg : AppColors.cardBg),
        borderRadius: BorderRadius.circular(18.w(context)),
        border: Border.all(
          color:
              borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.05)),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10.w(context),
            offset: Offset(0, 4.h(context)),
          ),
        ],
      ),
      child: child,
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.w(context)),
        child: card,
      );
    }
    return card;
  }
}

/// Reusable semantic status badge for Special Orders requests and orders.
class SpecialOrderStatusBadge extends StatelessWidget {
  final String status;

  const SpecialOrderStatusBadge({super.key, required this.status});

  Map<String, Color> _getBadgeColors(String status, bool isDark) {
    final norm = status.toUpperCase().trim();
    switch (norm) {
      case 'NEW':
        return {
          'bg': isDark
              ? Colors.blue.shade900.withValues(alpha: 0.4)
              : Colors.blue.shade50,
          'fg': isDark ? Colors.blue.shade200 : Colors.blue.shade700,
        };
      case 'UNDER_REVIEW':
        return {
          'bg': isDark
              ? Colors.orange.shade900.withValues(alpha: 0.4)
              : Colors.amber.shade50,
          'fg': isDark ? Colors.orange.shade200 : Colors.amber.shade900,
        };
      case 'QUOTED':
        return {
          'bg': isDark
              ? Colors.purple.shade900.withValues(alpha: 0.4)
              : Colors.purple.shade50,
          'fg': isDark ? Colors.purple.shade200 : Colors.purple.shade700,
        };
      case 'PENDING_SOURCING':
      case 'SOURCING':
        return {
          'bg': isDark
              ? Colors.amber.shade900.withValues(alpha: 0.4)
              : Colors.amber.shade50,
          'fg': isDark ? Colors.amber.shade200 : Colors.amber.shade900,
        };
      case 'READY_FOR_FULFILLMENT':
      case 'AWAITING_PICKUP':
      case 'SHIPPED':
        return {
          'bg': isDark
              ? Colors.blue.shade900.withValues(alpha: 0.4)
              : Colors.blue.shade50,
          'fg': isDark ? Colors.blue.shade200 : Colors.blue.shade700,
        };
      case 'PICKED_UP':
      case 'DELIVERED':
      case 'ACCEPTED':
      case 'CONFIRMED':
      case 'COMPLETED':
        return {
          'bg': isDark
              ? Colors.green.shade900.withValues(alpha: 0.4)
              : Colors.green.shade50,
          'fg': isDark ? Colors.green.shade200 : Colors.green.shade800,
        };
      case 'ORDER_CREATED':
        return {
          'bg': isDark
              ? Colors.teal.shade900.withValues(alpha: 0.4)
              : Colors.teal.shade50,
          'fg': isDark ? Colors.teal.shade200 : Colors.teal.shade800,
        };
      case 'REJECTED':
      case 'CANCELLED':
        return {
          'bg': AppColors.badgeRed.withValues(alpha: isDark ? 0.25 : 0.1),
          'fg': AppColors.badgeRed,
        };
      default:
        return {
          'bg': isDark ? Colors.grey.shade800 : Colors.grey.shade200,
          'fg': isDark ? Colors.grey.shade300 : Colors.grey.shade700,
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = _getBadgeColors(status, isDark);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10.w(context),
        vertical: 4.h(context),
      ),
      decoration: BoxDecoration(
        color: colors['bg'],
        borderRadius: BorderRadius.circular(12.w(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.w(context),
            height: 6.w(context),
            decoration: BoxDecoration(
              color: colors['fg'],
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 6.w(context)),
          Text(
            status,
            style: context.textTheme.bodySmall?.copyWith(
              color: colors['fg'],
              fontSize: 11.sp(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Informational "How Special Orders Work" 3-step card.
class SpecialOrderHowItWorksCard extends StatelessWidget {
  final AppStrings strings;
  final AppLanguage currentLang;

  const SpecialOrderHowItWorksCard({
    super.key,
    required this.strings,
    required this.currentLang,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      strings.howItWorksStep1,
      strings.howItWorksStep2,
      strings.howItWorksStep3,
    ];

    return SpecialOrderSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_outline,
                size: 20.sp(context),
                color: AppColors.primary,
              ),
              SizedBox(width: 8.w(context)),
              Text(
                strings.howSpecialOrdersWork,
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h(context)),
          ...steps.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final text = entry.value;

            return Padding(
              padding: EdgeInsets.only(bottom: 10.h(context)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22.w(context),
                    height: 22.w(context),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$idx',
                        style: context.textTheme.primaryTitleMini?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w(context)),
                  Expanded(
                    child: Text(
                      text,
                      style: context.textTheme.grayBodySmall?.copyWith(
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Support & Contact card for the Special Orders list screen.
class SpecialOrdersSupportCard extends StatelessWidget {
  final AppStrings strings;
  final VoidCallback? onTap;

  const SpecialOrdersSupportCard({
    super.key,
    required this.strings,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SpecialOrderSurfaceCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38.w(context),
            height: 38.w(context),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.support_agent_outlined,
              size: 20.sp(context),
              color: AppColors.primary,
            ),
          ),
          SizedBox(width: 12.w(context)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.needHelpTitle,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 2.h(context)),
                Text(
                  strings.needHelpDesc,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 14.sp(context),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

/// Request Progress Timeline Component for Request Details screen.
class SpecialOrderRequestTimeline extends StatelessWidget {
  final String status;
  final AppStrings strings;

  const SpecialOrderRequestTimeline({
    super.key,
    required this.status,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTerminalFailure =
        status.toUpperCase() == 'REJECTED' ||
        status.toUpperCase() == 'CANCELLED';

    final normStatus = status.toUpperCase().trim();
    final statusLabel = normStatus == 'NEW'
        ? strings.get('special_order_status_new')
        : normStatus == 'UNDER_REVIEW'
        ? strings.get('special_order_status_under_review')
        : normStatus == 'QUOTED'
        ? strings.get('special_order_status_quoted')
        : strings.get('special_order_stage_confirmed');

    if (isTerminalFailure) {
      return SpecialOrderSurfaceCard(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cancel_outlined,
              color: AppColors.badgeRed,
              size: 22.sp(context),
            ),
            SizedBox(width: 10.w(context)),
            Text(
              normStatus == 'REJECTED'
                  ? strings.get('special_order_status_rejected')
                  : strings.get('special_order_status_cancelled'),
              style: context.textTheme.titleMedium?.copyWith(
                color: AppColors.badgeRed,
              ),
            ),
          ],
        ),
      );
    }

    return SpecialOrderSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 8.w(context),
                      height: 8.w(context),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 8.w(context)),
                    Expanded(
                      child: Text(
                        statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w(context)),
              Text(
                strings.get('special_order_reply_time'),
                style: context.textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h(context)),

          OrderProgressStepper(currentStatus: status, strings: strings,
              stepLabels:[strings.get('special_order_status_new'),
                strings.get('special_order_status_under_review'),
                strings.get('special_order_status_quoted'),
                strings.get('special_order_stage_confirmed')]),
        ],
      ),
    );
  }
}

/// Authenticated Quotation Product Image View Component.
class QuotationItemImageView extends ConsumerStatefulWidget {
  final String requestId;
  final String quotationId;
  final String itemId;
  final double width;
  final double height;

  const QuotationItemImageView({
    super.key,
    required this.requestId,
    required this.quotationId,
    required this.itemId,
    this.width = 44,
    this.height = 44,
  });

  @override
  ConsumerState<QuotationItemImageView> createState() =>
      _QuotationItemImageViewState();
}

class _QuotationItemImageViewState
    extends ConsumerState<QuotationItemImageView> {
  Uint8List? _imageBytes;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _fetchImageBytes();
  }

  Future<void> _fetchImageBytes() async {
    try {
      final dio = ref.read(dioClientProvider);
      final url = ApiEndpoints.specialOrderMyQuotationImage(
        widget.requestId,
        widget.quotationId,
        widget.itemId,
      );
      final response = await dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );

      if (!mounted) return;

      if (response.statusCode == 200 &&
          response.data != null &&
          response.data!.isNotEmpty) {
        final contentType = response.headers.value('content-type') ?? '';
        if (contentType.startsWith('image/')) {
          setState(() {
            _imageBytes = Uint8List.fromList(response.data!);
            _isLoading = false;
          });
          return;
        }
      }

      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        width: widget.width.w(context),
        height: widget.height.w(context),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10.w(context)),
        ),
        child: Center(
          child: SizedBox(
            width: 14.w(context),
            height: 14.w(context),
            child: CircularProgressIndicator(strokeWidth: 2.w(context)),
          ),
        ),
      );
    }

    if (_hasError || _imageBytes == null) {
      return Container(
        width: widget.width.w(context),
        height: widget.height.w(context),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10.w(context)),
        ),
        child: Icon(
          Icons.image,
          size: 20.sp(context),
          color: AppColors.primary,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10.w(context)),
      child: Image.memory(
        _imageBytes!,
        width: widget.width.w(context),
        height: widget.height.w(context),
        fit: BoxFit.cover,
      ),
    );
  }
}

/// Dedicated Confirmed Special Order Progress Timeline Component.
class SpecialOrderProgress extends StatelessWidget {
  final String status;
  final String fulfillmentStatus;
  final AppStrings strings;

  const SpecialOrderProgress({
    super.key,
    required this.status,
    this.fulfillmentStatus = 'HOME_DELIVERY',
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {

    final normStatus = status.toUpperCase().trim();
    final statusLabel = normStatus == 'PENDING_SOURCING'
        ? strings.get('special_order_status_pending_sourcing')
        : normStatus == 'SOURCING'
        ? strings.get('special_order_status_sourcing_in_progress')
        : normStatus == 'READY_FOR_FULFILLMENT'
        ? strings.get('special_order_status_ready_for_fulfillment')
        : normStatus == 'AWAITING_PICKUP'
        ? strings.get('special_order_status_awaiting_pickup')
        : normStatus == 'PICKED_UP'
        ? strings.get('special_order_status_picked_up')
        : normStatus == 'DELIVERED'
        ? strings.get('special_order_status_delivered')
        : strings.get('special_order_stage_confirmed');

    return SpecialOrderSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8.w(context),
                height: 8.w(context),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 8.w(context)),
              Text(
                statusLabel,
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h(context)),

          OrderProgressStepperVertical(currentStatus: statusLabel, strings: strings,
              stepLabels:[strings.get('special_order_status_pending_sourcing'),
                strings.get('special_order_status_sourcing_in_progress'),
                strings.get('special_order_status_ready_for_fulfillment'),
                strings.get('special_order_status_awaiting_pickup'),
                strings.get('special_order_status_picked_up'),
                strings.get('special_order_status_delivered'),
                strings.get('special_order_stage_confirmed')]),
        ],
      ),
    );
  }
}

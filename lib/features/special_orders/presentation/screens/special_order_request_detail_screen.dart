import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';
import 'package:ecommerce/core/utils/app_date_utils.dart';
import 'package:ecommerce/core/widgets/app_error_widget.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';

import '../../models/special_order_request_model.dart';
import '../providers/special_orders_provider.dart';
import '../widgets/special_orders_ui_components.dart';
import 'confirmed_special_order_detail_screen.dart';
import 'special_order_create_screen.dart';
import 'special_order_quotation_screen.dart';

String _formatSpecialOrdersDate(String rawDate, AppLanguage currentLang) {
  return AppDateUtils.formatDate(
    rawDate,
    format: 'dd MMM yyyy · HH:mm',
    isArabic: currentLang == AppLanguage.ar,
  );
}

class SpecialOrderRequestDetailScreen extends ConsumerStatefulWidget {
  final String requestId;

  const SpecialOrderRequestDetailScreen({super.key, required this.requestId});

  @override
  ConsumerState<SpecialOrderRequestDetailScreen> createState() =>
      _SpecialOrderRequestDetailScreenState();
}

class _SpecialOrderRequestDetailScreenState
    extends ConsumerState<SpecialOrderRequestDetailScreen> {
  bool _isCancelling = false;

  Future<void> _handleCancelRequest(
    BuildContext context,
    SpecialOrderRequestModel request,
    AppStrings strings,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.get('cancel_confirm_title')),
        content: Text(strings.get('cancel_confirm_desc')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.get('keep_request')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.badgeRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.get('yes_cancel_request')),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        _isCancelling = true;
      });

      final messenger = ScaffoldMessenger.of(context);
      try {
        final repository = ref.read(specialOrdersRepositoryProvider);
        await repository.cancelRequest(request.id);

        if (!mounted) return;

        ref.invalidate(mySpecialOrdersRequestsControllerProvider);
        ref.invalidate(specialOrderRequestDetailProvider(request.id));

        messenger.showSnackBar(
          SnackBar(
            content: Text(strings.get('request_cancelled_success')),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isCancelling = false;
          });
        }
      }
    }
  }

  void _showAttachmentPreview(
    BuildContext context,
    SpecialOrderAttachmentModel att,
    AppStrings strings,
  ) {
    final sizeKb = (att.fileSize / 1024).toStringAsFixed(1);
    final isPdf =
        att.mimeType == 'application/pdf' ||
        att.fileName.toLowerCase().endsWith('.pdf');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(att.fileName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isPdf ? Icons.picture_as_pdf_outlined : Icons.image,
                  color: isPdf ? Colors.red : AppColors.primary,
                  size: 20.sp(context),
                ),
                SizedBox(width: 8.w(context)),
                Expanded(child: Text(att.mimeType)),
              ],
            ),
            SizedBox(height: 8.h(context)),
            Text(
              strings.get('file_size_label').replaceAll('{size}', sizeKb),
            ),
            if (isPdf) ...[
              SizedBox(height: 8.h(context)),
              Container(
                padding: EdgeInsets.all(8.w(context)),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8.w(context)),
                ),
                child: Text(strings.get('pdf_attached_notice')),
              ),
            ],
            if (att.isPrescription) ...[
              SizedBox(height: 8.h(context)),
              Chip(
                avatar: Icon(
                  Icons.medical_services_outlined,
                  size: 16.sp(context),
                ),
                label: Text(strings.get('prescription_document')),
                backgroundColor: Colors.tealAccent,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.get('close_label')),
          ),
        ],
      ),
    );
  }

  void _copyRequestReference(String refNumber, AppStrings strings) {
    Clipboard.setData(ClipboardData(text: refNumber));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(strings.get('copy_reference_success')),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final requestAsync = ref.watch(
      specialOrderRequestDetailProvider(widget.requestId),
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
          strings.requestDetails,
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          Container(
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
            child: IconButton(
              icon: Icon(Icons.more_horiz, size: 20.sp(context)),
              onPressed: () {},
            ),
          ),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: requestAsync.when(
          data: (request) {
            if (request == null) {
              return Center(child: Text(strings.failedToLoadSpecialOrders));
            }

            final canModify = [
              'NEW',
              'UNDER_REVIEW',
              'QUOTED',
              'ACCEPTED',
            ].contains(request.status.toUpperCase());
            final isQuoted = request.status.toUpperCase() == 'QUOTED';
            final isAccepted = request.status.toUpperCase() == 'ACCEPTED';
            final isOrderCreated =
                request.status.toUpperCase() == 'ORDER_CREATED' ||
                (request.finalOrderId != null &&
                    request.finalOrderId!.isNotEmpty);

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.all(16.w(context)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Request Information Summary Card
                        SpecialOrderSurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Text(
                                          '#${request.requestNumber}',
                                          style: context.textTheme.titleLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 18.sp(context),
                                              ),
                                        ),
                                        SizedBox(width: 6.w(context)),
                                        InkWell(
                                          onTap: () => _copyRequestReference(
                                            request.requestNumber,
                                            strings,
                                          ),
                                          child: Container(
                                            padding: EdgeInsets.all(
                                              4.w(context),
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? AppColors.darkSurface
                                                  : Colors.grey.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    6.w(context),
                                                  ),
                                            ),
                                            child: Icon(
                                              Icons.copy_outlined,
                                              size: 14.sp(context),
                                              color: isDark
                                                  ? Colors.white70
                                                  : Colors.black54,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SpecialOrderStatusBadge(
                                    status: request.status,
                                  ),
                                ],
                              ),
                              SizedBox(height: 6.h(context)),
                              Text(
                                '${strings.get('submitted_label')} ${_formatSpecialOrdersDate(request.createdAt, currentLang)}',
                                style: context.textTheme.labelMedium,
                              ),
                              if (request.contactPhone != null &&
                                  request.contactPhone!.isNotEmpty) ...[
                                SizedBox(height: 12.h(context)),
                                Divider(height: 1.h(context)),
                                SizedBox(height: 12.h(context)),
                                InkWell(
                                  borderRadius: BorderRadius.circular(
                                    10.w(context),
                                  ),
                                  onTap: () async {
                                    final rawPhone = request.contactPhone;
                                    if (rawPhone != null &&
                                        rawPhone.trim().isNotEmpty) {
                                      final cleaned = rawPhone.replaceAll(
                                        RegExp(r'[^\d+]'),
                                        '',
                                      );
                                      final uri = Uri.parse('tel:$cleaned');
                                      if (await canLaunchUrl(uri)) {
                                        await launchUrl(uri);
                                      }
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36.w(context),
                                        height: 36.w(context),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(
                                            alpha: 0.08,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10.w(context),
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.phone_outlined,
                                          size: 18.sp(context),
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      SizedBox(width: 10.w(context)),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              strings.get(
                                                'contact_number_label',
                                              ),
                                              style: context.textTheme.labelSmall
                                                  ?.copyWith(
                                                    letterSpacing: 0.5,
                                                  ),
                                            ),
                                            SizedBox(height: 2.h(context)),
                                            Text(
                                              request.contactPhone!,
                                              style:
                                                  context.textTheme.bodyMedium,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        SizedBox(height: 14.h(context)),

                        // Progress Timeline Component
                        SpecialOrderRequestTimeline(
                          status: request.status,
                          strings: strings,
                        ),

                        // Quotation Summary Card (when QUOTED or ACCEPTED)
                        if (isQuoted || isAccepted) ...[
                          SizedBox(height: 14.h(context)),
                          _QuotationSummaryCard(
                            requestId: request.id,
                            request: request,
                            currentLang: currentLang,
                            isDark: isDark,
                          ),
                        ],

                        if (request.rejectionReason != null &&
                            request.rejectionReason!.isNotEmpty) ...[
                          SizedBox(height: 14.h(context)),
                          SpecialOrderSurfaceCard(
                            borderColor: AppColors.badgeRed.withValues(
                              alpha: 0.3,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      color: AppColors.badgeRed,
                                      size: 18.sp(context),
                                    ),
                                    SizedBox(width: 6.w(context)),
                                    Text(
                                      strings.rejectionReason,
                                      style: context.textTheme.redLabelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 6.h(context)),
                                Text(
                                  request.rejectionReason!,
                                  style: context.textTheme.redLabelMedium,
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (request.notes != null &&
                            request.notes!.isNotEmpty) ...[
                          SizedBox(height: 14.h(context)),
                          SpecialOrderSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      strings.orderNote,
                                      style: context.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Text(
                                      strings.get('added_with_request'),
                                      style: context.textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                                SizedBox(height: 10.h(context)),
                                Container(
                                  padding: EdgeInsets.all(12.w(context)),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkSurface
                                        : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(
                                      12.w(context),
                                    ),
                                    border: Border(
                                      left: currentLang == AppLanguage.ar
                                          ? BorderSide.none
                                          : BorderSide(
                                              color: Colors.amber.shade700,
                                              width: 3.w(context),
                                            ),
                                      right: currentLang == AppLanguage.ar
                                          ? BorderSide(
                                              color: Colors.amber.shade700,
                                              width: 3.w(context),
                                            )
                                          : BorderSide.none,
                                    ),
                                  ),
                                  child: Text(
                                    request.notes!,
                                    style: context.textTheme.bodyMedium
                                        ?.copyWith(height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        SizedBox(height: 18.h(context)),

                        // Requested Items Header & Cards
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                strings.requestedItems,
                                style: context.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              '${request.items.length} ${strings.get('items_count_suffix')} · ${request.totalRequestedQuantity} ${strings.get('units_count_suffix')}',
                              style: context.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10.h(context)),

                        ...request.items.map(
                          (item) => SpecialOrderSurfaceCard(
                            margin: EdgeInsets.only(bottom: 10.h(context)),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 44.w(context),
                                  height: 44.w(context),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.08,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      12.w(context),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.widgets_outlined,
                                    size: 22.sp(context),
                                    color: AppColors.primary,
                                  ),
                                ),
                                SizedBox(width: 12.w(context)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: context.textTheme.titleMedium,
                                      ),
                                      if (item.specifications != null &&
                                          item.specifications!.isNotEmpty) ...[
                                        SizedBox(height: 4.h(context)),
                                        Text(
                                          '${strings.get('specifications_prefix')}: ${item.specifications!}',
                                          style: context.textTheme.labelMedium,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '×${item.quantity}',
                                      style: context.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16.sp(context),
                                          ),
                                    ),
                                    SizedBox(height: 2.h(context)),
                                    Text(
                                      strings.get('quantity_badge_label'),
                                      style: context.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Attachments Section
                        if (request.attachments.isNotEmpty) ...[
                          SizedBox(height: 16.h(context)),
                          Text(
                            strings.addPhoto,
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8.h(context)),
                          ...request.attachments.map(
                            (att) => SpecialOrderSurfaceCard(
                              margin: EdgeInsets.only(bottom: 6.h(context)),
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w(context),
                                vertical: 10.h(context),
                              ),
                              onTap: () => _showAttachmentPreview(
                                context,
                                att,
                                strings,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    att.fileName.toLowerCase().endsWith('.pdf')
                                        ? Icons.picture_as_pdf_outlined
                                        : Icons.attach_file,
                                    size: 18.sp(context),
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 8.w(context)),
                                  Expanded(
                                    child: Text(
                                      att.fileName,
                                      style: context.textTheme.bodyMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (att.isPrescription)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 6.w(context),
                                        vertical: 2.h(context),
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.teal.withValues(
                                          alpha: 0.15,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          6.w(context),
                                        ),
                                      ),
                                      child: Text(
                                        'Rx',
                                        style: TextStyle(
                                          color: Colors.teal,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10.sp(context),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        // Quotation Status Notice
                        if (!isQuoted && !isAccepted && !isOrderCreated) ...[
                          SizedBox(height: 16.h(context)),
                          SpecialOrderSurfaceCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 38.w(context),
                                  height: 38.w(context),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade50,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.notifications_none_outlined,
                                    color: Colors.amber.shade800,
                                    size: 20.sp(context),
                                  ),
                                ),
                                SizedBox(width: 12.w(context)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.get('quote_not_ready_title'),
                                        style: context.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14.sp(context),
                                            ),
                                      ),
                                      SizedBox(height: 2.h(context)),
                                      Text(
                                        strings.get('quote_not_ready_desc'),
                                        style: context.textTheme.labelMedium,
                                      ),
                                    ],
                                  ),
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

                // Sticky Bottom Action Area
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (canModify && !isQuoted) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 13.sp(context),
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                              SizedBox(width: 4.w(context)),
                              Text(
                                strings.get('cancelling_cannot_be_undone'),
                                style: context.textTheme.labelMedium,
                              ),
                            ],
                          ),
                          SizedBox(height: 10.h(context)),
                        ],

                        if (isQuoted || isAccepted) ...[
                          AppButton(
                            text: strings.get('view_quotation_details'),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SpecialOrderQuotationScreen(
                                    requestId: request.id,
                                    request: request,
                                  ),
                                ),
                              );
                            },
                          ),
                          if (canModify) SizedBox(height: 8.h(context)),
                        ],

                        if (isOrderCreated && request.finalOrderId != null) ...[
                          AppButton(
                            text: strings.get('view_confirmed_order'),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ConfirmedSpecialOrderDetailScreen(
                                        orderId: request.finalOrderId!,
                                      ),
                                ),
                              );
                            },
                          ),
                        ] else if (canModify && !isQuoted) ...[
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
                                  onPressed: _isCancelling
                                      ? null
                                      : () => _handleCancelRequest(
                                          context,
                                          request,
                                          strings,
                                        ),
                                  child: _isCancelling
                                      ? SizedBox(
                                          height: 18.w(context),
                                          width: 18.w(context),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.w(context),
                                          ),
                                        )
                                      : Text(
                                          strings.get('cancel_request'),
                                          style: context.textTheme.titleMedium
                                              ?.copyWith(
                                                color: AppColors.badgeRed,
                                              ),
                                        ),
                                ),
                              ),
                              SizedBox(width: 12.w(context)),
                              Expanded(
                                flex: 1,
                                child: AppButton(
                                  text: strings.get('edit_request'),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            SpecialOrderCreateScreen(
                                              editingRequest: request,
                                            ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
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
              specialOrderRequestDetailProvider(widget.requestId),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuotationSummaryCard extends ConsumerWidget {
  final String requestId;
  final SpecialOrderRequestModel request;
  final AppLanguage currentLang;
  final bool isDark;

  const _QuotationSummaryCard({
    required this.requestId,
    required this.request,
    required this.currentLang,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotationAsync = ref.watch(specialOrderQuotationProvider(requestId));
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);

    return quotationAsync.when(
      data: (quotation) {
        if (quotation == null) return const SizedBox.shrink();

        final isAccepted = quotation.isAccepted;

        return SpecialOrderSurfaceCard(
          borderColor: isAccepted ? Colors.green.shade700 : AppColors.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        isAccepted
                            ? Icons.check_circle_outline
                            : Icons.local_offer_outlined,
                        color: isAccepted ? Colors.green : AppColors.primary,
                        size: 20.sp(context),
                      ),
                      SizedBox(width: 8.w(context)),
                      Text(
                        isAccepted
                            ? strings.get('accepted_quotation')
                            : strings.get('special_order_stage_quoted'),
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isAccepted ? Colors.green : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  SpecialOrderStatusBadge(status: quotation.status),
                ],
              ),
              SizedBox(height: 10.h(context)),
              Row(
                children: [
                  Text(
                    strings
                        .get('available_items_count')
                        .replaceAll(
                          '{count}',
                          quotation.availableProducts.length.toString(),
                        ),
                    style: context.textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  if (quotation.suggestedProducts.isNotEmpty) ...[
                    SizedBox(width: 12.w(context)),
                    Text(
                      strings
                          .get('suggested_items_count')
                          .replaceAll(
                            '{count}',
                            quotation.suggestedProducts.length.toString(),
                          ),
                      style: context.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: 4.h(context)),
              Text(
                strings
                    .get('lead_time_label')
                    .replaceAll('{days}', quotation.sourcingDays.toString())
                    .replaceAll('{unit}', strings.get('days_unit_label')),
                style: context.textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              if (quotation.notes != null && quotation.notes!.isNotEmpty) ...[
                SizedBox(height: 8.h(context)),
                Text(
                  quotation.notes!,
                  style: context.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              SizedBox(height: 12.h(context)),
              AppButton(
                text: strings.viewQuotationDetails,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SpecialOrderQuotationScreen(
                        requestId: requestId,
                        request: request,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
      loading: () => SpecialOrderSurfaceCard(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(12.w(context)),
            child: const CircularProgressIndicator(),
          ),
        ),
      ),
      error: (e, st) => SpecialOrderSurfaceCard(
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              color: Colors.orange,
              size: 20.sp(context),
            ),
            SizedBox(width: 8.w(context)),
            Expanded(
              child: Text(
                strings.viewQuotationDetails,
                style: context.textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: () =>
                  ref.invalidate(specialOrderQuotationProvider(requestId)),
              child: Text(strings.get('retry_label')),
            ),
          ],
        ),
      ),
    );
  }
}

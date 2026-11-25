import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';
import 'package:ecommerce/features/auth/presentation/providers/user_provider.dart';
import 'package:ecommerce/features/storefront/presentation/providers/storefront_provider.dart';
import '../../data/special_orders_draft_storage.dart';
import '../../models/special_order_request_model.dart';
import '../providers/special_orders_provider.dart';
import 'special_order_request_detail_screen.dart';

class RequestedItemFormModel {
  final TextEditingController nameController;
  final TextEditingController specsController;
  int quantity;
  String? productId;
  String? variantId;

  RequestedItemFormModel({
    required String name,
    this.quantity = 1,
    String? specs,
    this.productId,
    this.variantId,
  })  : nameController = TextEditingController(text: name),
        specsController = TextEditingController(text: specs ?? '');

  void dispose() {
    nameController.dispose();
    specsController.dispose();
  }
}

class SpecialOrderCreateScreen extends ConsumerStatefulWidget {
  final String? prefilledProductName;
  final String? prefilledProductId;
  final String? prefilledVariantId;
  final SpecialOrderRequestModel? editingRequest;

  const SpecialOrderCreateScreen({
    super.key,
    this.prefilledProductName,
    this.prefilledProductId,
    this.prefilledVariantId,
    this.editingRequest,
  });

  @override
  ConsumerState<SpecialOrderCreateScreen> createState() =>
      _SpecialOrderCreateScreenState();
}

class _SpecialOrderCreateScreenState
    extends ConsumerState<SpecialOrderCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  final List<RequestedItemFormModel> _items = [];
  bool _isSubmitting = false;
  String? _errorMessage;

  String? _initialUserId;
  String? _initialTenantSlug;
  String? _initialSessionId;

  @override
  void initState() {
    super.initState();

    _initialUserId = ref.read(currentUserProvider).value?.id;
    _initialTenantSlug = ref.read(selectedTenantSlugProvider);
    _initialSessionId = ref.read(sessionCoordinatorProvider).currentSessionId;

    if (widget.editingRequest != null) {
      final req = widget.editingRequest!;
      _phoneController.text = req.contactPhone ?? '';
      _notesController.text = req.notes ?? '';
      if (req.items.isNotEmpty) {
        for (final item in req.items) {
          _items.add(
            RequestedItemFormModel(
              name: item.name,
              quantity: item.quantity,
              specs: item.specifications,
              productId: item.productId,
              variantId: item.variantId,
            ),
          );
        }
      } else {
        _addItem();
      }
    } else {
      _addItem(
        name: widget.prefilledProductName ?? '',
        productId: widget.prefilledProductId,
        variantId: widget.prefilledVariantId,
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAndPromptDraft();
      });
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _notesController.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  bool _isScopeValid() {
    final currentUserId = ref.read(currentUserProvider).value?.id;
    final currentTenantSlug = ref.read(selectedTenantSlugProvider);
    final currentSessionId =
        ref.read(sessionCoordinatorProvider).currentSessionId;

    if (currentUserId == null || currentSessionId == null || currentSessionId.isEmpty) {
      return false;
    }

    _initialUserId ??= currentUserId;
    _initialTenantSlug ??= currentTenantSlug;
    _initialSessionId ??= currentSessionId;

    return currentUserId == _initialUserId &&
        currentTenantSlug == _initialTenantSlug &&
        currentSessionId == _initialSessionId;
  }

  void _addItem({String name = '', String? productId, String? variantId}) {
    if (_items.length >= 20) return;
    setState(() {
      _items.add(
        RequestedItemFormModel(
          name: name,
          quantity: 1,
          productId: productId,
          variantId: variantId,
        ),
      );
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) return;
    setState(() {
      final removed = _items.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _checkAndPromptDraft() async {
    if (!_isScopeValid()) return;

    final user = ref.read(currentUserProvider).value;
    final tenantSlug = ref.read(selectedTenantSlugProvider);
    if (user == null) return;

    final storage = ref.read(specialOrdersDraftStorageProvider);
    final draft = await storage.getDraft(
      tenantSlug: tenantSlug,
      userId: user.id,
    );

    if (!_isScopeValid()) return;

    if (draft != null && draft.items.isNotEmpty && mounted) {
      final localizationAsync = ref.read(appLocalizationLoaderProvider);
      final currentLang = ref.read(languageProvider);
      final strings = AppStrings(localizationAsync.value ?? {}, currentLang);

      final restore = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(strings.mySpecialOrders),
          content: Text(
            currentLang == AppLanguage.ar
                ? 'هل ترغب في استعادة المسودة السابقة؟'
                : 'Would you like to restore your saved draft?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                currentLang == AppLanguage.ar ? 'تجاهل' : 'Discard',
                style: const TextStyle(color: Colors.red),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(currentLang == AppLanguage.ar ? 'استعادة' : 'Restore'),
            ),
          ],
        ),
      );

      if (!_isScopeValid()) return;

      if (restore == true && mounted) {
        setState(() {
          if (draft.contactPhone != null) {
            _phoneController.text = draft.contactPhone!;
          }
          if (draft.notes != null) {
            _notesController.text = draft.notes!;
          }
          for (final item in _items) {
            item.dispose();
          }
          _items.clear();
          for (final draftItem in draft.items) {
            _items.add(
              RequestedItemFormModel(
                name: draftItem.name,
                quantity: draftItem.quantity,
                specs: draftItem.specifications,
                productId: draftItem.productId,
                variantId: draftItem.variantId,
              ),
            );
          }
        });
      } else {
        await storage.clearDraft(tenantSlug: tenantSlug, userId: user.id);
      }
    }
  }

  void _saveCurrentDraft() async {
    if (!_isScopeValid() || widget.editingRequest != null) return;

    final user = ref.read(currentUserProvider).value;
    final tenantSlug = ref.read(selectedTenantSlugProvider);
    if (user == null) return;

    final storage = ref.read(specialOrdersDraftStorageProvider);
    final draftItems = _items
        .where((i) => i.nameController.text.trim().isNotEmpty)
        .map(
          (i) => SpecialOrderDraftItem(
            name: i.nameController.text.trim(),
            quantity: i.quantity,
            specifications: i.specsController.text.trim().isEmpty
                ? null
                : i.specsController.text.trim(),
            productId: i.productId,
            variantId: i.variantId,
          ),
        )
        .toList();

    if (draftItems.isEmpty) return;

    final draft = SpecialOrderDraft(
      contactPhone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      items: draftItems,
      savedAt: DateTime.now(),
    );

    await storage.saveDraft(
      tenantSlug: tenantSlug,
      userId: user.id,
      draft: draft,
    );
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isScopeValid()) {
      setState(() {
        _errorMessage = 'Session or tenant scope changed during submission';
      });
      return;
    }

    if (_items.every((i) => i.nameController.text.trim().isEmpty)) {
      setState(() {
        _errorMessage = 'Please specify at least one product name';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final repository = ref.read(specialOrdersRepositoryProvider);
      final idempotencyKey =
          'req_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';

      final requestJson = <String, dynamic>{
        if (_phoneController.text.trim().isNotEmpty)
          'contactPhone': _phoneController.text.trim(),
        if (_notesController.text.trim().isNotEmpty)
          'notes': _notesController.text.trim(),
        'items': _items
            .where((i) => i.nameController.text.trim().isNotEmpty)
            .map(
              (i) => {
                'name': i.nameController.text.trim(),
                'quantity': i.quantity,
                if (i.specsController.text.trim().isNotEmpty)
                  'specifications': i.specsController.text.trim(),
                if (i.productId != null) 'productId': i.productId,
                if (i.variantId != null) 'variantId': i.variantId,
              },
            )
            .toList(),
      };

      final SpecialOrderRequestModel result;
      if (widget.editingRequest != null) {
        result = await repository.editRequest(
          requestId: widget.editingRequest!.id,
          idempotencyKey: idempotencyKey,
          requestJson: requestJson,
        );
      } else {
        result = await repository.createRequest(
          idempotencyKey: idempotencyKey,
          requestJson: requestJson,
        );

        if (_isScopeValid()) {
          final user = ref.read(currentUserProvider).value;
          final tenantSlug = ref.read(selectedTenantSlugProvider);
          if (user != null) {
            try {
              final storage = ref.read(specialOrdersDraftStorageProvider);
              await storage.clearDraft(
                tenantSlug: tenantSlug,
                userId: user.id,
              );
            } catch (_) {}
          }
        }
      }

      if (!mounted || !_isScopeValid()) return;

      ref.invalidate(mySpecialOrdersRequestsControllerProvider);

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SpecialOrderRequestDetailScreen(requestId: result.id),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final storefrontAsync = ref.watch(storefrontProvider);
    final storefront = storefrontAsync.value;
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final instructions = currentLang == AppLanguage.ar
        ? storefront?.specialOrders.instructionsAr
        : storefront?.specialOrders.instructionsEn;

    return AppScaffold(
      appBar: AppBar(
        title: Text(
          widget.editingRequest != null
              ? (currentLang == AppLanguage.ar ? 'تعديل الطلب' : 'Edit Request')
              : strings.requestAProduct,
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.all(20.w(context)),
          child: Form(
            key: _formKey,
            onChanged: _saveCurrentDraft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (instructions != null && instructions.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w(context)),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12.w(context)),
                    ),
                    child: Text(
                      instructions,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h(context)),
                ],

                if (widget.editingRequest != null &&
                    ['QUOTED', 'ACCEPTED'].contains(widget.editingRequest!.status.toUpperCase())) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w(context)),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12.w(context)),
                      border: Border.all(color: Colors.amber.shade700),
                    ),
                    child: Text(
                      currentLang == AppLanguage.ar
                          ? 'ملاحظة: إعادة تقديم الطلب ستؤدي إلى إلغاء عرض السعر الحالي.'
                          : 'Notice: Resubmitting this request will invalidate the current quotation offer.',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: Colors.amber.shade900,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h(context)),
                ],

                Text(
                  currentLang == AppLanguage.ar ? 'رقم الهاتف' : 'Contact Phone',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6.h(context)),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: '+965...',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    filled: true,
                    fillColor: isDark ? AppColors.darkCardBg : AppColors.cardBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.w(context)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                SizedBox(height: 24.h(context)),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.requestedItems,
                      style: context.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_items.length < 20)
                      TextButton.icon(
                        onPressed: () => _addItem(),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(
                          currentLang == AppLanguage.ar
                              ? 'إضافة منتج'
                              : 'Add Item',
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 12.h(context)),

                ..._items.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;

                  return Container(
                    margin: EdgeInsets.only(bottom: 16.h(context)),
                    padding: EdgeInsets.all(14.w(context)),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCardBg : AppColors.cardBg,
                      borderRadius: BorderRadius.circular(14.w(context)),
                      border: Border.all(
                        color: isDark
                            ? Colors.grey.shade800
                            : Colors.grey.shade200,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${currentLang == AppLanguage.ar ? 'المنتج' : 'Product'} #${idx + 1}',
                              style: context.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_items.length > 1)
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 20,
                                ),
                                onPressed: () => _removeItem(idx),
                              ),
                          ],
                        ),
                        SizedBox(height: 8.h(context)),
                        TextFormField(
                          controller: item.nameController,
                          validator: (val) {
                            if (idx == 0 && (val == null || val.trim().isEmpty)) {
                              return currentLang == AppLanguage.ar
                                  ? 'هذا الحقل مطلوب'
                                  : 'This field is required';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            hintText: currentLang == AppLanguage.ar
                                ? 'اسم المنتج المطلوب'
                                : 'Product Name',
                            filled: true,
                            fillColor: isDark
                                ? AppColors.darkSurface
                                : Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.w(context)),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        SizedBox(height: 10.h(context)),
                        Row(
                          children: [
                            Text(
                              strings.quantityLabel,
                              style: context.textTheme.bodyMedium,
                            ),
                            SizedBox(width: 12.w(context)),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: item.quantity > 1
                                  ? () => setState(() => item.quantity--)
                                  : null,
                            ),
                            Text(
                              '${item.quantity}',
                              style: context.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: item.quantity < 10000
                                  ? () => setState(() => item.quantity++)
                                  : null,
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h(context)),
                        TextFormField(
                          controller: item.specsController,
                          decoration: InputDecoration(
                            hintText: currentLang == AppLanguage.ar
                                ? 'المواصفات (الحجم، الماركة، التركيز...)'
                                : 'Specifications (Size, Brand, Details...)',
                            filled: true,
                            fillColor: isDark
                                ? AppColors.darkSurface
                                : Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.w(context)),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                SizedBox(height: 16.h(context)),

                Text(
                  strings.orderNote,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6.h(context)),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: currentLang == AppLanguage.ar
                        ? 'أضف أي ملاحظات إضافية عن الطلب...'
                        : 'Add any additional notes about your request...',
                    filled: true,
                    fillColor: isDark ? AppColors.darkCardBg : AppColors.cardBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.w(context)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                if (_errorMessage != null) ...[
                  SizedBox(height: 16.h(context)),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],

                SizedBox(height: 28.h(context)),

                AppButton(
                  text: widget.editingRequest != null
                      ? (currentLang == AppLanguage.ar ? 'حفظ التعديلات' : 'Save Changes')
                      : (currentLang == AppLanguage.ar ? 'إرسال الطلب' : 'Submit Request'),
                  isLoading: _isSubmitting,
                  onPressed: _submitRequest,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

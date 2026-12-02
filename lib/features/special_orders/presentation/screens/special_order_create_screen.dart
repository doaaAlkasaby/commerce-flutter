import 'dart:math';
import 'package:dio/dio.dart';
import 'package:ecommerce/core/widgets/app_text_field.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ecommerce/core/config/tenant_config.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/localization/app_localizations.dart';
import 'package:ecommerce/core/network/dio_client.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/widgets/app_button.dart';
import 'package:ecommerce/core/widgets/app_scaffold.dart';
import 'package:ecommerce/features/auth/presentation/providers/user_provider.dart';

import '../../data/special_orders_draft_storage.dart';
import '../../models/special_order_request_model.dart';
import '../providers/special_orders_provider.dart';
import '../widgets/special_orders_ui_components.dart';
import 'special_order_request_detail_screen.dart';

class RequestedItemFormModel {
  final String? existingId;
  final TextEditingController nameController;
  final TextEditingController specsController;
  final FocusNode nameFocusNode;
  final GlobalKey cardKey;
  int quantity;
  String? productId;
  String? variantId;
  XFile? itemImage;

  RequestedItemFormModel({
    this.existingId,
    required String name,
    this.quantity = 1,
    String? specs,
    this.productId,
    this.variantId,
    this.itemImage,
    FocusNode? nameFocusNode,
    GlobalKey? cardKey,
  })  : nameController = TextEditingController(text: name),
        specsController = TextEditingController(text: specs ?? ''),
        nameFocusNode = nameFocusNode ?? FocusNode(),
        cardKey = cardKey ?? GlobalKey();

  void dispose() {
    nameController.dispose();
    specsController.dispose();
    nameFocusNode.dispose();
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

  String _selectedCountryCode = '+966';
  final List<RequestedItemFormModel> _items = [];
  final List<XFile> _generalAttachments = [];
  final Set<String> _removedAttachmentIds = {};
  final ImagePicker _picker = ImagePicker();

  bool _isSubmitting = false;
  String? _errorMessage;
  late String _idempotencyKey;

  String? _initialUserId;
  String? _initialTenantSlug;
  String? _initialSessionId;

  @override
  void initState() {
    super.initState();
    _idempotencyKey =
        'so_req_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(100000)}';

    _initialUserId =
        ref.read(currentUserProvider).asData?.value?.id ??
        ref.read(currentUserProvider).value?.id;
    _initialTenantSlug = ref.read(selectedTenantSlugProvider);
    _initialSessionId = ref.read(sessionCoordinatorProvider).currentSessionId;

    if (widget.editingRequest != null) {
      final req = widget.editingRequest!;
      if (req.contactPhone != null && req.contactPhone!.isNotEmpty) {
        if (req.contactPhone!.startsWith('+966')) {
          _selectedCountryCode = '+966';
          _phoneController.text = req.contactPhone!
              .replaceFirst('+966', '')
              .trim();
        } else if (req.contactPhone!.startsWith('+965')) {
          _selectedCountryCode = '+965';
          _phoneController.text = req.contactPhone!
              .replaceFirst('+965', '')
              .trim();
        } else if (req.contactPhone!.startsWith('+971')) {
          _selectedCountryCode = '+971';
          _phoneController.text = req.contactPhone!
              .replaceFirst('+971', '')
              .trim();
        } else {
          _phoneController.text = req.contactPhone!;
        }
      }
      _notesController.text = req.notes ?? '';
      if (req.items.isNotEmpty) {
        for (final item in req.items) {
          _items.add(
            RequestedItemFormModel(
              existingId: item.id,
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
    final activeUser =
        ref.read(currentUserProvider).asData?.value ??
        ref.read(currentUserProvider).value;
    final currentUserId = activeUser?.id ?? _initialUserId;
    final currentTenantSlug = ref.read(selectedTenantSlugProvider);
    final currentSessionId = ref
        .read(sessionCoordinatorProvider)
        .currentSessionId;

    if (_initialUserId == null && currentUserId != null) {
      _initialUserId = currentUserId;
    }
    _initialTenantSlug ??= currentTenantSlug;
    _initialSessionId ??= currentSessionId;

    if (currentUserId == null ||
        currentSessionId == null ||
        currentSessionId.isEmpty) {
      return false;
    }

    return currentUserId == _initialUserId &&
        currentTenantSlug == _initialTenantSlug &&
        currentSessionId == _initialSessionId;
  }

  int get _totalAttachmentCount {
    int itemImageCount = _items.where((i) => i.itemImage != null).length;
    int existingCount =
        (widget.editingRequest?.attachments.length ?? 0) -
        _removedAttachmentIds.length;
    return itemImageCount + _generalAttachments.length + max(0, existingCount);
  }

  int get _requiredFieldsLeftCount {
    int count = 0;
    if (_phoneController.text.trim().isEmpty) count++;
    for (final item in _items) {
      if (item.nameController.text.trim().isEmpty) count++;
    }
    return count;
  }

  Future<bool> _validateFileSize(XFile file) async {
    final length = await file.length();
    return length > 0 && length <= 3 * 1024 * 1024; // 3 MiB
  }

  String? _validateContactPhone(String? val, AppStrings strings) {
    if (val == null || val.trim().isEmpty) {
      return strings.phoneRequired;
    }
    final trimmed = val.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    final phoneRegex = RegExp(r'^[0-9]{7,15}$');
    if (!phoneRegex.hasMatch(trimmed)) {
      return strings.invalidPhoneFormat;
    }
    return null;
  }

  void _addItem({String name = '', String? productId, String? variantId}) {
    if (_items.length >= 20) return;
    if (_items.isNotEmpty && _items.last.nameController.text.trim().isEmpty) {
      _formKey.currentState?.validate();
      return;
    }
    final newItem = RequestedItemFormModel(
      name: name,
      quantity: 1,
      productId: productId,
      variantId: variantId,
    );
    setState(() {
      _items.add(newItem);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      newItem.nameFocusNode.requestFocus();
      if (newItem.cardKey.currentContext != null) {
        Scrollable.ensureVisible(
          newItem.cardKey.currentContext!,
          alignment: 0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) return;
    setState(() {
      final removed = _items.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _pickItemImage(
    RequestedItemFormModel item,
    AppStrings strings,
  ) async {
    if (_isSubmitting) return;

    if (_totalAttachmentCount >= 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.attachmentsLimitReached),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final source = await showModalBottomSheet<String>(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20.w(context)),
        ),
      ),
      backgroundColor: isDark ? AppColors.darkCardBg : Colors.white,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16.w(context)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40.w(context),
                height: 4.h(context),
                margin: EdgeInsets.only(bottom: 16.h(context)),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2.w(context)),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                  size: 22.sp(context),
                ),
                title: Text(
                  strings.get('camera_label'),
                  style: context.textTheme.titleMedium,
                ),
                onTap: () => Navigator.of(ctx).pop('camera'),
              ),
              Divider(height: 1.h(context), color: Colors.grey.withValues(alpha: 0.2)),
              ListTile(
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                  size: 22.sp(context),
                ),
                title: Text(
                  strings.get('gallery_label'),
                  style: context.textTheme.titleMedium,
                ),
                onTap: () => Navigator.of(ctx).pop('gallery'),
              ),
              Divider(height: 1.h(context), color: Colors.grey.withValues(alpha: 0.2)),
              ListTile(
                leading: Icon(
                  Icons.folder_open_outlined,
                  color: AppColors.primary,
                  size: 22.sp(context),
                ),
                title: Text(
                  strings.get('files_folders_label'),
                  style: context.textTheme.titleMedium,
                ),
                onTap: () => Navigator.of(ctx).pop('files'),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    XFile? pickedImage;

    if (source == 'camera') {
      pickedImage = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
    } else if (source == 'gallery') {
      pickedImage = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
    } else if (source == 'files') {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'gif', 'webp'],
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final fileName = file.name.trim().isNotEmpty
            ? file.name.trim()
            : (file.path?.split('/').last ?? 'image.png');
        if (file.path != null && file.path!.isNotEmpty) {
          pickedImage = XFile(file.path!, name: fileName);
        } else if (file.bytes != null && file.size > 0) {
          pickedImage = XFile.fromData(
            file.bytes!,
            name: fileName,
            path: file.path,
            mimeType: 'image/${file.extension?.toLowerCase() ?? 'png'}',
          );
        }
      }
    }

    if (pickedImage != null && mounted) {
      final ok = await _validateFileSize(pickedImage);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.attachmentTooLarge),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      setState(() {
        item.itemImage = pickedImage;
      });
    }
  }

  Future<void> _pickGeneralAttachment(AppStrings strings) async {
    if (_isSubmitting) return;

    if (_totalAttachmentCount >= 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.attachmentsLimitReached),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final source = await showModalBottomSheet<String>(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20.w(context)),
        ),
      ),
      backgroundColor: isDark ? AppColors.darkCardBg : Colors.white,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16.w(context)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40.w(context),
                height: 4.h(context),
                margin: EdgeInsets.only(bottom: 16.h(context)),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2.w(context)),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primary,
                  size: 22.sp(context),
                ),
                title: Text(
                  strings.get('camera_label'),
                  style: context.textTheme.titleMedium,
                ),
                onTap: () => Navigator.of(ctx).pop('camera'),
              ),
              Divider(height: 1.h(context), color: Colors.grey.withValues(alpha: 0.2)),
              ListTile(
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                  size: 22.sp(context),
                ),
                title: Text(
                  strings.get('gallery_label'),
                  style: context.textTheme.titleMedium,
                ),
                onTap: () => Navigator.of(ctx).pop('gallery'),
              ),
              Divider(height: 1.h(context), color: Colors.grey.withValues(alpha: 0.2)),
              ListTile(
                leading: Icon(
                  Icons.folder_open_outlined,
                  color: AppColors.primary,
                  size: 22.sp(context),
                ),
                title: Text(
                  strings.get('files_folders_label'),
                  style: context.textTheme.titleMedium,
                ),
                onTap: () => Navigator.of(ctx).pop('files'),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    XFile? attachment;

    if (source == 'camera') {
      attachment = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
    } else if (source == 'gallery') {
      attachment = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
    } else if (source == 'files') {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'gif', 'webp', 'pdf'],
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final fileName = file.name.trim().isNotEmpty
            ? file.name.trim()
            : (file.path?.split('/').last ?? 'attachment');
        if (file.path != null && file.path!.isNotEmpty) {
          attachment = XFile(file.path!, name: fileName);
        } else if (file.bytes != null && file.size > 0) {
          attachment = XFile.fromData(
            file.bytes!,
            name: fileName,
            path: file.path,
            mimeType: file.extension?.toLowerCase() == 'pdf'
                ? 'application/pdf'
                : 'image/${file.extension?.toLowerCase() ?? 'png'}',
          );
        }
      }
    }

    if (attachment != null && mounted) {
      final ok = await _validateFileSize(attachment);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.attachmentTooLarge),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _generalAttachments.add(attachment!);
      });
    }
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
          content: Text(strings.get('restore_draft_prompt')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                strings.get('discard_label'),
                style: context.textTheme.redLabelMedium,
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(strings.get('restore_label')),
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

    if (draftItems.isEmpty && _notesController.text.trim().isEmpty) {
      await storage.clearDraft(tenantSlug: tenantSlug, userId: user.id);
      return;
    }

    final fullPhone = _phoneController.text.trim().isEmpty
        ? null
        : '$_selectedCountryCode ${_phoneController.text.trim()}';

    final draft = SpecialOrderDraft(
      contactPhone: fullPhone,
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

  Future<void> _submitForm(AppStrings strings) async {
    if (_isSubmitting) return;

    if (!_isScopeValid()) {
      setState(() {
        _errorMessage = strings.sessionScopeExpiredMessage;
      });
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final itemsPayload = _items.map((i) {
        final map = <String, dynamic>{
          'name': i.nameController.text.trim(),
          'quantity': i.quantity,
        };
        if (i.existingId != null) {
          map['id'] = i.existingId;
        }
        if (i.specsController.text.trim().isNotEmpty) {
          map['specifications'] = i.specsController.text.trim();
        }
        if (i.productId != null) {
          map['productId'] = i.productId;
        }
        if (i.variantId != null) {
          map['variantId'] = i.variantId;
        }
        return map;
      }).toList();

      final requestJson = <String, dynamic>{'items': itemsPayload};

      if (_phoneController.text.trim().isNotEmpty) {
        requestJson['contactPhone'] =
            '$_selectedCountryCode ${_phoneController.text.trim()}';
      }
      if (_notesController.text.trim().isNotEmpty) {
        requestJson['notes'] = _notesController.text.trim();
      }
      if (_removedAttachmentIds.isNotEmpty) {
        requestJson['removeAttachmentIds'] = _removedAttachmentIds.toList();
      }

      final files = <MapEntry<String, MultipartFile>>[];

      for (int i = 0; i < _items.length; i++) {
        final item = _items[i];
        if (item.itemImage != null) {
          final bytes = await item.itemImage!.readAsBytes();
          if (bytes.isNotEmpty) {
            files.add(
              MapEntry(
                'itemImage-$i',
                MultipartFile.fromBytes(bytes, filename: item.itemImage!.name),
              ),
            );
          }
        }
      }

      for (final file in _generalAttachments) {
        final bytes = await file.readAsBytes();
        if (bytes.isNotEmpty) {
          files.add(
            MapEntry(
              'attachment',
              MultipartFile.fromBytes(bytes, filename: file.name),
            ),
          );
        }
      }

      if (!_isScopeValid()) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _errorMessage = strings.sessionScopeExpiredMessage;
        });
        return;
      }

      final repository = ref.read(specialOrdersRepositoryProvider);
      SpecialOrderRequestModel result;

      if (widget.editingRequest != null) {
        result = await repository.editRequest(
          requestId: widget.editingRequest!.id,
          idempotencyKey: _idempotencyKey,
          requestJson: requestJson,
          files: files.isNotEmpty ? files : null,
        );
      } else {
        result = await repository.createRequest(
          idempotencyKey: _idempotencyKey,
          requestJson: requestJson,
          files: files.isNotEmpty ? files : null,
        );
      }

      if (!_isScopeValid()) return;

      final user = ref.read(currentUserProvider).value;
      final tenantSlug = ref.read(selectedTenantSlugProvider);
      if (user != null && widget.editingRequest == null) {
        final storage = ref.read(specialOrdersDraftStorageProvider);
        await storage.clearDraft(tenantSlug: tenantSlug, userId: user.id);
      }

      ref.invalidate(mySpecialOrdersRequestsControllerProvider);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SpecialOrderRequestDetailScreen(requestId: result.id),
        ),
      );
    } catch (e) {
      if (!_isScopeValid() || !mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = strings.failedToProcessRequest;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizationAsync = ref.watch(appLocalizationLoaderProvider);
    final currentLang = ref.watch(languageProvider);
    final strings = AppStrings(localizationAsync.value ?? {}, currentLang);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isEdit = widget.editingRequest != null;
    final reqFieldsLeft = _requiredFieldsLeftCount;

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
          isEdit ? strings.editSpecialOrder : strings.requestAProduct,
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          onChanged: () {
            setState(() {});
            _saveCurrentDraft();
          },
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.all(16.w(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subtitle Intro Text
                Text(
                  strings.requestIntroDesc,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 16.h(context)),

                if (widget.editingRequest != null &&
                    widget.editingRequest!.status.toUpperCase() ==
                        'QUOTED') ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w(context)),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12.w(context)),
                      border: Border.all(color: Colors.amber.shade700),
                    ),
                    child: Text(
                      strings.get('quotation_invalidation_warning'),
                      style: context.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? Colors.amber.shade200
                            : Colors.amber.shade900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h(context)),
                ],

                if (_errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w(context)),
                    decoration: BoxDecoration(
                      color: AppColors.badgeRed.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12.w(context)),
                      border: Border.all(
                        color: AppColors.badgeRed.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: AppColors.badgeRed,
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h(context)),
                ],

                // Requested Items Header Row
                Row(
                  children: [
                    Text(
                      strings.requestedItems,
                      style: context.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 8.w(context)),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w(context),
                        vertical: 2.h(context),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10.w(context)),
                      ),
                      child: Text(
                        '${_items.length}',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.sp(context),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h(context)),

                _orderItemsWidget(isDark, strings),

                _contactPhoneFieldWidget(strings, isDark),

                // Order Note Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.orderNote,
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      strings.optionalTag,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h(context)),
                AppTextField(
                  controller: _notesController,
                  hintText: strings.orderNoteHint,
                  maxLines: 3,
                  enabled: !_isSubmitting,
                  maxLength: 300,
                  bkgColor: isDark
                      ? AppColors.darkSurface
                      : AppColors.lightCardBg,
                ),

                SizedBox(height: 20.h(context)),

                // Attachments Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.addPhoto,
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      strings.optionalTag,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                _orderAttachmentsWidget(strings, isDark),
                // Sticky Bottom Action Area
                _submitWidget(strings, isDark, isEdit, reqFieldsLeft),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _contactPhoneFieldWidget(AppStrings strings, bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Text(
              strings.contactPhone,
              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              ' *',
              style: TextStyle(
                color: AppColors.badgeRed,
                fontWeight: FontWeight.bold,
                fontSize: 14.sp(context),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h(context)),

        // Phone Input Box with Country Dropdown & Divider
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(14.w(context)),
            border: Border.all(
              color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10.w(context)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCountryCode,
                    isDense: true,
                    items: const [
                      DropdownMenuItem(value: '+966', child: Text('+966')),
                      DropdownMenuItem(value: '+965', child: Text('+965')),
                      DropdownMenuItem(value: '+971', child: Text('+971')),
                    ],
                    onChanged: _isSubmitting
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() {
                                _selectedCountryCode = val;
                              });
                            }
                          },
                  ),
                ),
              ),
              Container(
                height: 24.h(context),
                width: 1.w(context),
                color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
              ),
              SizedBox(width: 8.w(context)),
              Expanded(
                child: TextFormField(
                  controller: _phoneController,
                  enabled: !_isSubmitting,
                  validator: (val) => _validateContactPhone(val, strings),
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: strings.phoneNumber,
                    hintStyle: context.textTheme.labelMedium,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 12.h(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 6.h(context)),
        Text(
          strings.contactPhoneHint,
          style: context.textTheme.bodySmall?.copyWith(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        SizedBox(height: 20.h(context)),
      ],
    );
  }

  Widget _orderItemsWidget(bool isDark, AppStrings strings) {
    return Column(
      children: [
        // Product Cards List
        ..._items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;

          return SpecialOrderSurfaceCard(
            key: item.cardKey,
            margin: EdgeInsets.only(bottom: 14.h(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Item Badge & Trash Button Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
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
                              '${index + 1}',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 11.sp(context),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w(context)),
                        Text(
                          strings.productBadgeLabel,
                          style: context.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    if (_items.length > 1)
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                          size: 20.sp(context),
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () => _removeItem(index),
                      ),
                  ],
                ),
                SizedBox(height: 12.h(context)),

                // Product Name Input
                Text(
                  strings.productNameLabel,
                  style: context.textTheme.bodyMedium,
                ),
                SizedBox(height: 6.h(context)),
                AppTextField(
                  controller: item.nameController,
                  focusNode: item.nameFocusNode,
                  enabled: !_isSubmitting,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return strings.productNameRequired;
                    }
                    return null;
                  },
                  bkgColor: isDark
                      ? AppColors.darkBackground
                      : AppColors.lightBackground,
                ),

                SizedBox(height: 12.h(context)),

                // Specifications Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.specifications,
                      style: context.textTheme.bodyMedium,
                    ),
                    Text(
                      strings.optionalTag,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h(context)),
                AppTextField(
                  controller: item.specsController,
                  enabled: !_isSubmitting,
                  maxLines: 2,
                  bkgColor: isDark
                      ? AppColors.darkBackground
                      : AppColors.lightBackground,
                ),

                SizedBox(height: 14.h(context)),

                // Quantity Stepper Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.quantityLabel,
                          style: context.textTheme.bodyMedium,
                        ),
                        Text(
                          strings.get('units_label'),
                          style: context.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),

                    // Stepper Box
                    Container(
                      height: 38.h(context),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(10.w(context)),
                        border: Border.all(
                          color: isDark
                              ? Colors.grey.shade700
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            iconSize: 18.sp(context),
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.remove),
                            onPressed: (!_isSubmitting && item.quantity > 1)
                                ? () {
                                    setState(() {
                                      item.quantity--;
                                      _saveCurrentDraft();
                                    });
                                  }
                                : null,
                          ),
                          Container(
                            height: 38.h(context),
                            width: 1.w(context),
                            color: isDark
                                ? Colors.grey.shade700
                                : Colors.grey.shade300,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w(context),
                            ),
                            child: Text(
                              '${item.quantity}',
                              style: context.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            height: 38.h(context),
                            width: 1.w(context),
                            color: isDark
                                ? Colors.grey.shade700
                                : Colors.grey.shade300,
                          ),
                          IconButton(
                            iconSize: 18.sp(context),
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.add),
                            onPressed: (!_isSubmitting && item.quantity < 10000)
                                ? () {
                                    setState(() {
                                      item.quantity++;
                                      _saveCurrentDraft();
                                    });
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 12.h(context)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.addProductPhoto,
                      style: context.textTheme.bodyMedium,
                    ),
                    Text(
                      strings.optionalTag,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h(context)),
                // Product Photo Action Button
                InkWell(
                  onTap: _isSubmitting
                      ? null
                      : () => _pickItemImage(item, strings),
                  borderRadius: BorderRadius.circular(20.w(context)),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w(context),
                      vertical: 8.h(context),
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20.w(context)),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.image,
                          size: 16.sp(context),
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6.w(context)),
                        Flexible(
                          child: Text(
                            strings.addProductPhoto,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 6.h(context)),
                if (item.itemImage != null)
                  Text(
                    item.itemImage!.name.trim().isNotEmpty
                        ? item.itemImage!.name
                        : item.itemImage!.path.split('/').last,
                    style: context.textTheme.labelSmall,
                  ),
              ],
            ),
          );
        }),

        // Add Another Product Button
        if (_items.length < 20) ...[
          InkWell(
            onTap: _isSubmitting ? null : () => _addItem(),
            borderRadius: BorderRadius.circular(16.w(context)),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 14.h(context)),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.darkBkg,
                borderRadius: BorderRadius.circular(16.w(context)),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Center(
                child: Text(
                  strings.addAnotherProduct,
                  style: context.textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 20.h(context)),
        ],
      ],
    );
  }

  Widget _submitWidget(
    AppStrings strings,
    bool isDark,
    bool isEdit,
    reqFieldsLeft,
  ) {
    return Container(
      padding: EdgeInsets.all(16.w(context)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBg : Colors.white,
        borderRadius: BorderRadius.circular(18.w(context)),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  reqFieldsLeft > 0
                      ? strings.requiredFieldsLeft.replaceAll(
                          '{count}',
                          '$reqFieldsLeft',
                        )
                      : strings.readyToSubmit,
                  style: context.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                Text(
                  strings.replyIn24h,
                  style: context.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade800,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h(context)),
            AppButton(
              text: isEdit ? strings.editSpecialOrder : strings.submitRequest,
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : () => _submitForm(strings),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderAttachmentsWidget(AppStrings strings, bool isDark) {
    return Column(
      children: [
        SizedBox(height: 8.h(context)),

        // Add Image or PDF Action Button
        SpecialOrderSurfaceCard(
          onTap: _isSubmitting ? null : () => _pickGeneralAttachment(strings),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 34.w(context),
                    height: 34.w(context),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.attach_file,
                      size: 18.sp(context),
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 10.w(context)),
                  Expanded(
                    child: Text(
                      strings.addImageOrPdf,
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.add,
                    color: AppColors.primary,
                    size: 20.sp(context),
                  ),
                ],
              ),

              // List of Picked Attachments
              ..._generalAttachments.asMap().entries.map((entry) {
                final idx = entry.key;
                final file = entry.value;
                final fileName = file.name.trim().isNotEmpty
                    ? file.name
                    : (file.path.split('/').last);
                final isPdf = fileName.toLowerCase().endsWith('.pdf');

                return Container(
                  margin: EdgeInsets.only(bottom: 8.h(context)),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w(context),
                    vertical: 0.h(context),
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    borderRadius: BorderRadius.circular(10.w(context)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 1.h(context),
                        color: Colors.grey.shade200,
                        margin: EdgeInsets.only(
                          top: 5.h(context),
                          bottom: 15.h(context),
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            isPdf ? Icons.picture_as_pdf : Icons.attach_file,
                            size: 16.sp(context),
                            color: isPdf
                                ? AppColors.badgeRed
                                : context.textTheme.bodySmall?.color,
                          ),
                          SizedBox(width: 8.w(context)),
                          Expanded(
                            child: Text(
                              fileName,
                              style: context.textTheme.labelMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          InkWell(
                            onTap: _isSubmitting
                                ? null
                                : () {
                                    setState(() {
                                      _generalAttachments.removeAt(idx);
                                    });
                                  },
                            child: Icon(Icons.close, size: 16.sp(context)),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        SizedBox(height: 4.h(context)),
        Text(
          strings.attachmentsSupportingHint,
          style: context.textTheme.bodySmall?.copyWith(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),

        SizedBox(height: 24.h(context)),
      ],
    );
  }
}

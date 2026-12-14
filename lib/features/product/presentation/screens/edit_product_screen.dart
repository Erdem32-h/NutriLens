import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/product_categories.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/providers/monetization_provider.dart'
    show deviceIdServiceProvider, scanLimitServiceProvider;
import '../../../../core/services/ai_failure_kind.dart';
import '../../../../core/services/gemini_ai_service.dart'
    show GeminiServiceException, NutritionOcrResult;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../../core/utils/ocr_image_prep.dart';
import '../../domain/entities/nutriments_entity.dart';
import '../../domain/entities/product_entity.dart';
import '../providers/ocr_provider.dart';
import '../providers/product_provider.dart';
import '../category_display.dart';

class EditProductScreen extends ConsumerStatefulWidget {
  final String barcode;
  final Map<String, dynamic>? productInfo;

  const EditProductScreen({super.key, required this.barcode, this.productInfo});

  @override
  ConsumerState<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends ConsumerState<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _ingredientsController;
  late TextEditingController _energyController;
  late TextEditingController _fatController;
  late TextEditingController _saturatedFatController;
  late TextEditingController _transFatController;
  late TextEditingController _carbsController;
  late TextEditingController _sugarsController;
  late TextEditingController _saltController;
  late TextEditingController _fiberController;
  late TextEditingController _proteinController;

  File? _selectedImage;
  bool _saving = false;
  String? _selectedCategory;
  // Track WHICH OCR target is currently scanning so only that button shows
  // its spinner. Using a single bool flagged BOTH buttons as busy and made
  // the user think the nutrition scan had auto-fired off the ingredients
  // photo.
  _OcrTarget? _ocrProcessingTarget;
  _OcrStage? _ocrStage;
  ProductEntity? _existingProduct;
  bool _isNewProduct = false;
  bool _initialProductInfoApplied = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _brandController = TextEditingController();
    _ingredientsController = TextEditingController();
    _energyController = TextEditingController();
    _fatController = TextEditingController();
    _saturatedFatController = TextEditingController();
    _transFatController = TextEditingController();
    _carbsController = TextEditingController();
    _sugarsController = TextEditingController();
    _saltController = TextEditingController();
    _fiberController = TextEditingController();
    _proteinController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _ingredientsController.dispose();
    _energyController.dispose();
    _fatController.dispose();
    _saturatedFatController.dispose();
    _transFatController.dispose();
    _carbsController.dispose();
    _sugarsController.dispose();
    _saltController.dispose();
    _fiberController.dispose();
    _proteinController.dispose();
    super.dispose();
  }

  void _populateFromProduct(ProductEntity product) {
    if (_existingProduct != null) return;
    _existingProduct = product;
    _selectedCategory = product.category;
    _nameController.text = product.productName ?? '';
    _brandController.text = product.brands ?? '';
    _ingredientsController.text = product.ingredientsText ?? '';
    _energyController.text = product.nutriments.energyKcal?.toString() ?? '';
    _fatController.text = product.nutriments.fat?.toString() ?? '';
    _saturatedFatController.text =
        product.nutriments.saturatedFat?.toString() ?? '';
    _transFatController.text = product.nutriments.transFat?.toString() ?? '';
    _carbsController.text = product.nutriments.carbohydrates?.toString() ?? '';
    _sugarsController.text = product.nutriments.sugars?.toString() ?? '';
    _saltController.text = product.nutriments.salt?.toString() ?? '';
    _fiberController.text = product.nutriments.fiber?.toString() ?? '';
    _proteinController.text = product.nutriments.proteins?.toString() ?? '';
  }

  void _applyInitialProductInfo() {
    if (_initialProductInfoApplied) return;
    _initialProductInfoApplied = true;

    final info = widget.productInfo;
    if (info == null) return;

    final productName = info['productName'] as String?;
    final brand = info['brand'] as String?;
    final frontPhotoPath = info['frontPhotoPath'] as String?;

    if (_nameController.text.isEmpty && productName != null) {
      _nameController.text = productName;
    }
    if (_brandController.text.isEmpty && brand != null) {
      _brandController.text = brand;
    }
    if (_selectedImage == null &&
        frontPhotoPath != null &&
        frontPhotoPath.isNotEmpty) {
      _selectedImage = File(frontPhotoPath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final productAsync = ref.watch(productByBarcodeProvider(widget.barcode));

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        title: Text(l10n.editProduct),
        backgroundColor: Colors.transparent,
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.colors.primary,
                    ),
                  )
                : Text(
                    // Same label + same handler as the bottom CTA: both save
                    // then open the product detail (score) page via _save.
                    l10n.saveAndView,
                    style: TextStyle(
                      color: context.colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ],
      ),
      body: productAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: context.colors.primary),
        ),
        error: (_, _) {
          // Error loading = treat as new product
          _isNewProduct = true;
          _applyInitialProductInfo();
          return _buildForm(context, null);
        },
        data: (product) {
          if (product != null) {
            _populateFromProduct(product);
          } else {
            _isNewProduct = true;
            _applyInitialProductInfo();
          }
          return _buildForm(context, product);
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, ProductEntity? product) {
    final l10n = context.l10n;

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Info banner for new product or missing info
          if (_isNewProduct)
            _buildInfoBanner(
              context,
              icon: Icons.add_circle_outline_rounded,
              color: context.colors.primary,
              bgColor: context.colors.primary.withValues(alpha: 0.08),
              text: l10n.newProductHint,
            )
          else if (_hasMissingInfo(product))
            _buildInfoBanner(
              context,
              icon: Icons.info_outline_rounded,
              color: const Color(0xFFFF9800),
              bgColor: const Color(0xFFFFF3E0),
              text: l10n.completeProductInfo,
            ),

          const SizedBox(height: 8),

          // Barcode display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: cozyCardDecoration(
              context,
            ).copyWith(borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                Icon(
                  Icons.qr_code_rounded,
                  size: 20,
                  color: context.colors.textMuted,
                ),
                const SizedBox(width: 10),
                Text(
                  '${l10n.barcode}: ${widget.barcode}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Product Photo
          _buildPhotoSection(context),
          const SizedBox(height: 24),

          // Product Name (required)
          _buildTextField(
            controller: _nameController,
            label: '${l10n.productName} *',
            icon: Icons.label_outline_rounded,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return l10n.fieldRequired;
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Brand (required)
          _buildTextField(
            controller: _brandController,
            label: '${l10n.brandName} *',
            icon: Icons.business_outlined,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return l10n.fieldRequired;
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Category (required)
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: '${l10n.category} *',
              prefixIcon: const Icon(Icons.category_outlined, size: 20),
              filled: true,
              fillColor: context.colors.surfaceCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.3),
                ),
              ),
            ),
            items: [
              for (final c in ProductCategories.all)
                DropdownMenuItem(value: c, child: Text(categoryLabel(l10n, c))),
            ],
            validator: (v) => v == null ? l10n.fieldRequired : null,
            onChanged: (v) => setState(() => _selectedCategory = v),
          ),
          const SizedBox(height: 16),

          // Ingredients (required)
          _buildTextField(
            controller: _ingredientsController,
            label: '${l10n.ingredientsTextLabel} *',
            icon: Icons.list_alt_rounded,
            maxLines: 4,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return l10n.fieldRequired;
              }
              return null;
            },
          ),
          const SizedBox(height: 8),

          // OCR Scan Ingredients button
          _buildOcrButton(
            context,
            target: _OcrTarget.ingredients,
            label: l10n.scanIngredients,
            icon: Icons.document_scanner_rounded,
            onTap: () => _scanWithOcr(_OcrTarget.ingredients),
          ),
          const SizedBox(height: 24),

          // Nutrition Section Header
          Text(
            l10n.nutritionFacts,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '(${l10n.portion100g})',
            style: TextStyle(fontSize: 12, color: context.colors.textMuted),
          ),
          const SizedBox(height: 12),

          // OCR Scan Nutrition button
          _buildOcrButton(
            context,
            target: _OcrTarget.nutrition,
            label: l10n.scanNutrition,
            icon: Icons.document_scanner_rounded,
            onTap: () => _scanWithOcr(_OcrTarget.nutrition),
          ),
          const SizedBox(height: 16),

          // Nutrition Fields - 2 columns
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: _energyController,
                  label: '${l10n.energyValue} *',
                  suffix: 'kcal',
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.fieldRequired;
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  controller: _fatController,
                  label: l10n.fatLabel,
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: _saturatedFatController,
                  label: l10n.saturatedFatLabel,
                  suffix: 'g',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  controller: _transFatController,
                  label: l10n.transFatLabel,
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: _carbsController,
                  label: l10n.carbohydrateLabel,
                  suffix: 'g',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  controller: _sugarsController,
                  label: l10n.sugarLabel,
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: _saltController,
                  label: l10n.saltLabel,
                  suffix: 'g',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildNumberField(
                  controller: _fiberController,
                  label: l10n.fiberLabel,
                  suffix: 'g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildNumberField(
                  controller: _proteinController,
                  label: l10n.proteinLabel,
                  suffix: 'g',
                ),
              ),
              const Expanded(child: SizedBox()),
            ],
          ),
          const SizedBox(height: 32),

          // Save button
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: _saving ? null : context.colors.primaryGradient,
              color: _saving ? context.colors.surfaceCard2 : null,
              borderRadius: BorderRadius.circular(50),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _saving ? null : _save,
                borderRadius: BorderRadius.circular(50),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: _saving
                      ? Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.colors.primary,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.check_rounded,
                              color: Colors.black,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              l10n.saveAndView,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ── OCR ──────────────────────────────────────────────────────────────

  Widget _buildOcrButton(
    BuildContext context, {
    required _OcrTarget target,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isThisOneScanning = _ocrProcessingTarget == target;
    final isAnyScanning = _ocrProcessingTarget != null;
    return GestureDetector(
      // Block both buttons while EITHER is scanning (only one AI request
      // at a time, single rate-limit slot), but only show the spinner on the
      // button that was actually tapped.
      onTap: isAnyScanning ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: context.colors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: context.colors.primary.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isThisOneScanning)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.colors.primary,
                ),
              )
            else
              Icon(icon, size: 20, color: context.colors.primary),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                isThisOneScanning ? _ocrStageText(context, _ocrStage) : label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.colors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _scanWithOcr(_OcrTarget target) async {
    final l10n = context.l10n;

    // Pick image from camera or gallery.
    //
    // Don't clamp size here — `prepareOcrImage` (worker isolate) downscales
    // to 3200px on the long edge AFTER baking EXIF rotation. Picker's max*
    // clamp happens before orientation is resolved on some Android OEMs,
    // which can produce misshapen/rotated bytes that vision models read sideways.
    final source = await _showOcrSourcePicker();
    if (source == null) return;

    XFile? xFile;
    try {
      xFile = await _picker.pickImage(source: source, imageQuality: 95);
    } catch (_) {
      return;
    }
    if (xFile == null) return;

    setState(() {
      _ocrProcessingTarget = target;
      _ocrStage = _OcrStage.preparingImage;
    });

    try {
      final deviceHash = await ref.read(deviceIdServiceProvider).deviceHash();
      switch (target) {
        case _OcrTarget.ingredients:
          // Ingredients OCR goes through the gemini-proxy edge function
          // (OpenRouter → gemini-2.5-flash), including allergen warnings in
          // the returned text. Anon-allowed + device-hash rate-limited.
          final rawBytes = await File(xFile.path).readAsBytes();
          _setOcrStage(_OcrStage.preparingImage);
          final prepared = await prepareOcrImage(rawBytes);
          final languageCode = ref.read(localeProvider).languageCode;

          String? ingredientsText;
          try {
            _setOcrStage(_OcrStage.sendingToAi);
            ingredientsText = await ref
                .read(geminiAiServiceProvider)
                .extractIngredientsFromBase64(
                  prepared.base64,
                  deviceHash: deviceHash,
                );
          } on GeminiServiceException catch (e) {
            debugPrint('[OCR] Gemini ingredients service failure: $e');
            if (!mounted) return;
            _showAiFailure(e);
            return;
          }

          if (!mounted) return;

          if (ingredientsText == null || ingredientsText.trim().isEmpty) {
            // Sentinel returned: photo missed the ingredients section.
            _showMessage(l10n.ocrNoText);
            return;
          }

          _setOcrStage(_OcrStage.fillingForm);
          setState(() {
            _ingredientsController.text = ingredientsText!;
          });
          debugPrint(
            '[OCR] ingredients via Gemini Flash, '
            'language=$languageCode, len=${ingredientsText.length}',
          );
          if (_selectedCategory == null &&
              _nameController.text.trim().isNotEmpty) {
            final guess = await ref
                .read(geminiAiServiceProvider)
                .classifyCategory(
                  productName: _nameController.text.trim(),
                  ingredientsText: ingredientsText,
                );
            if (mounted && ProductCategories.isValid(guess)) {
              setState(() => _selectedCategory = guess);
            }
          }
          _showMessage(l10n.ocrSuccess);

        case _OcrTarget.nutrition:
          final rawBytes = await File(xFile.path).readAsBytes();

          // Nutrition tables often have both "100 g" and "portion" columns,
          // so the prompt picks the 100 g / 100 ml values. Goes through the
          // gemini-proxy edge function (OpenRouter → gemini-2.5-flash); no ML
          // Kit fallback — if the service is unreachable, show a service
          // warning instead of the misleading "no text found" copy.
          late final NutritionOcrResult nutritionResult;
          try {
            _setOcrStage(_OcrStage.preparingImage);
            final prepared = await prepareOcrImage(rawBytes);
            _setOcrStage(_OcrStage.sendingToAi);
            final result = await ref
                .read(geminiAiServiceProvider)
                .extractNutritionFromBase64(
                  prepared.base64,
                  deviceHash: deviceHash,
                );
            nutritionResult =
                result ??
                const NutritionOcrResult(
                  energyKcal: 0,
                  fat: 0,
                  saturatedFat: 0,
                  transFat: 0,
                  carbohydrates: 0,
                  sugars: 0,
                  salt: 0,
                  fiber: 0,
                  protein: 0,
                );
          } on GeminiServiceException catch (e) {
            debugPrint('[OCR] Gemini nutrition service failure: $e');
            if (!mounted) return;
            _showAiFailure(e);
            return;
          }

          if (!mounted) return;

          _setOcrStage(_OcrStage.fillingForm);
          setState(() {
            final assignments = <(TextEditingController, double?, int)>[
              (_energyController, nutritionResult.energyKcal, 1),
              (_fatController, nutritionResult.fat, 1),
              (_saturatedFatController, nutritionResult.saturatedFat, 1),
              (_transFatController, nutritionResult.transFat, 1),
              (_carbsController, nutritionResult.carbohydrates, 1),
              (_sugarsController, nutritionResult.sugars, 1),
              (_saltController, nutritionResult.salt, 3),
              (_fiberController, nutritionResult.fiber, 1),
              (_proteinController, nutritionResult.protein, 1),
            ];
            for (final (controller, value, decimals) in assignments) {
              controller.text = (value ?? 0).toStringAsFixed(decimals);
            }
          });
          debugPrint(
            '[OCR] nutrition via Gemini Flash: '
            'kcal=${nutritionResult.energyKcal}, fat=${nutritionResult.fat}, '
            'carbs=${nutritionResult.carbohydrates}, '
            'protein=${nutritionResult.protein}',
          );
          _showMessage(l10n.ocrSuccess);
      }
    } catch (e) {
      debugPrint('[OCR] error: $e');
      if (mounted) _showMessage(l10n.ocrFailed);
    } finally {
      if (mounted) {
        setState(() {
          _ocrProcessingTarget = null;
          _ocrStage = null;
        });
      }
    }
  }

  void _setOcrStage(_OcrStage stage) {
    if (!mounted) return;
    setState(() => _ocrStage = stage);
  }

  String _ocrStageText(BuildContext context, _OcrStage? stage) {
    final l10n = context.l10n;
    return switch (stage) {
      _OcrStage.preparingImage => l10n.ocrPreparingImage,
      _OcrStage.sendingToAi => l10n.ocrAnalyzingWithAi,
      _OcrStage.fillingForm => l10n.ocrFillingForm,
      null => l10n.ocrProcessing,
    };
  }

  Future<ImageSource?> _showOcrSourcePicker() async {
    final l10n = context.l10n;

    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: context.colors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: context.colors.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt_rounded,
                  color: context.colors.primary,
                ),
                title: Text(l10n.takePhoto),
                onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
              ),
              ListTile(
                leading: Icon(
                  Icons.photo_library_rounded,
                  color: context.colors.primary,
                ),
                title: Text(l10n.chooseFromGallery),
                onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── UI Builders ─────────────────────────────────────────────────────

  Widget _buildInfoBanner(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required Color bgColor,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoSection(BuildContext context) {
    final l10n = context.l10n;
    final existingImageUrl = _existingProduct?.imageUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.productPhoto,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: context.colors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _showImagePickerOptions,
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: context.colors.surfaceCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.colors.border.withValues(alpha: 0.5),
                style: BorderStyle.solid,
              ),
            ),
            child: _selectedImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(19),
                    child: Image.file(_selectedImage!, fit: BoxFit.cover),
                  )
                : existingImageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(19),
                    child: Image.network(
                      existingImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _buildPhotoPlaceholder(context),
                    ),
                  )
                : _buildPhotoPlaceholder(context),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoPlaceholder(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_a_photo_rounded,
          size: 40,
          color: context.colors.textMuted,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.takePhoto,
          style: TextStyle(fontSize: 13, color: context.colors.textMuted),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: TextStyle(color: context.colors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: maxLines == 1 ? Icon(icon, size: 20) : null,
        filled: true,
        fillColor: context.colors.surfaceCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: context.colors.border.withValues(alpha: 0.3),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: context.colors.border.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: context.colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: context.colors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: context.colors.error, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }

  Widget _buildNumberField({
    required TextEditingController controller,
    required String label,
    required String suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: validator,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
      style: TextStyle(color: context.colors.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 12, color: context.colors.textMuted),
        suffixText: suffix,
        suffixStyle: TextStyle(
          fontSize: 12,
          color: context.colors.textMuted,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: context.colors.surfaceCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: context.colors.border.withValues(alpha: 0.3),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: context.colors.border.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.colors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.colors.error, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        isDense: true,
      ),
    );
  }

  // ── Image Picker ────────────────────────────────────────────────────

  void _showImagePickerOptions() {
    final l10n = context.l10n;

    showModalBottomSheet(
      context: context,
      backgroundColor: context.colors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: context.colors.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt_rounded,
                  color: context.colors.primary,
                ),
                title: Text(l10n.takePhoto),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.photo_library_rounded,
                  color: context.colors.primary,
                ),
                title: Text(l10n.chooseFromGallery),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final xFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (xFile != null) {
        setState(() {
          _selectedImage = File(xFile.path);
        });
      }
    } catch (_) {
      // Image picking cancelled or failed
    }
  }

  // ── Save ────────────────────────────────────────────────────────────

  bool _hasMissingInfo(ProductEntity? product) {
    if (product == null) return true;
    return !product.hasEssentialData;
  }

  double _parseDouble(String text) {
    if (text.trim().isEmpty) return 0.0;
    final normalized = text.replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0.0;
  }

  Future<void> _save() async {
    final l10n = context.l10n;

    // Validate required fields. Show a message + live inline errors so an
    // empty required field can't silently no-op the save — that silent return
    // is what looked like a "screen reset" to users.
    if (!_formKey.currentState!.validate()) {
      _showMessage(l10n.completeProductInfo);
      return;
    }

    setState(() => _saving = true);

    try {
      // Step 1: Auth check
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) {
        _showMessage(l10n.saveFailedAuth);
        return;
      }

      // Step 2: Upload product photo (optional, non-fatal)
      String? imageUrl = _existingProduct?.imageUrl;
      if (_selectedImage != null) {
        final uploadedPath = await _uploadImage(userId);
        if (uploadedPath != null) {
          imageUrl = uploadedPath;
        }
        // If uploadedPath is null, it failed.
        // We log error but proceed with previous image or gracefully handle it.
      }

      // Step 3: Build nutriments and calculate HP Score
      final ingredientsText = _ingredientsController.text.isNotEmpty
          ? _ingredientsController.text
          : null;
      var additiveTags = _existingProduct?.additivesTags ?? const <String>[];
      if (ingredientsText != null) {
        final ocrService = ref.read(ocrServiceProvider);
        final parsedIngredients = await ocrService.parseIngredients(
          ingredientsText,
        );
        final parsedTags = {
          ...parsedIngredients.detectedAdditives,
          ...parsedIngredients.unmatchedAdditives,
        }.toList();
        if (parsedTags.isNotEmpty || _isNewProduct) {
          additiveTags = parsedTags;
        }
      }
      final nutriments = NutrimentsEntity(
        energyKcal: _parseDouble(_energyController.text),
        fat: _parseDouble(_fatController.text),
        saturatedFat: _parseDouble(_saturatedFatController.text),
        transFat: _parseDouble(_transFatController.text),
        carbohydrates: _parseDouble(_carbsController.text),
        sugars: _parseDouble(_sugarsController.text),
        salt: _parseDouble(_saltController.text),
        fiber: _parseDouble(_fiberController.text),
        proteins: _parseDouble(_proteinController.text),
      );

      // Calculate HP Score with full data
      final calculator = ref.read(hpScoreCalculatorProvider);
      final hpResult = await calculator.calculateFull(
        additivesTags: additiveTags,
        nutriments: nutriments,
        novaGroup: _existingProduct?.novaGroup,
        ingredientsText: ingredientsText,
      );

      final updatedProduct = ProductEntity(
        barcode: widget.barcode,
        productName: _nameController.text.isNotEmpty
            ? _nameController.text
            : null,
        brands: _brandController.text.isNotEmpty ? _brandController.text : null,
        imageUrl: imageUrl,
        ingredientsText: ingredientsText,
        allergensTags: _existingProduct?.allergensTags ?? const [],
        additivesTags: additiveTags,
        novaGroup: _existingProduct?.novaGroup,
        nutriscoreGrade: _existingProduct?.nutriscoreGrade,
        nutriments: nutriments,
        categoriesTags: _existingProduct?.categoriesTags ?? const [],
        countriesTags: _existingProduct?.countriesTags ?? const [],
        category: _selectedCategory,
        hpScore: hpResult.hpScore,
        hpChemicalLoad: hpResult.chemicalLoad,
        hpRiskFactor: hpResult.riskFactor,
        hpNutriFactor: hpResult.nutriFactor,
      );

      // A genuinely new product earns permanent scan credits, but the server
      // decides whether this row qualifies — an incomplete one earns nothing.
      // Read the balance either side of the write instead of assuming, so the
      // message we show is what actually happened.
      final scanLimits = ref.read(scanLimitServiceProvider);
      final creditsBefore = _isNewProduct
          ? await scanLimits.creditBalance()
          : 0;

      // Step 4: Save to Supabase community_products
      try {
        final communitySource = ref.read(communityProductSourceProvider);
        await communitySource.addProduct(
          product: updatedProduct,
          userId: userId,
          source: _isNewProduct ? 'user_created' : 'user_edit',
        );
      } on SocketException {
        if (mounted) _showMessage(l10n.saveFailedNetwork);
        return;
      } catch (e) {
        debugPrint('[EditProduct] Supabase save error: $e');
        if (mounted) _showMessage(l10n.saveFailedDatabase);
        return;
      }

      // Step 5: Update local cache (non-fatal)
      try {
        final localDS = ref.read(productLocalDataSourceProvider);
        await localDS.cacheProduct(updatedProduct);
      } catch (_) {
        // Cache write failed — proceed without it
      }

      final creditsEarned = _isNewProduct
          ? (await scanLimits.creditBalance()) - creditsBefore
          : 0;

      // Step 6: Invalidate and navigate
      ref.invalidate(productByBarcodeProvider(widget.barcode));

      if (!mounted) return;

      // Capture messenger BEFORE navigation disposes this Scaffold
      final messenger = ScaffoldMessenger.of(context);

      // Navigate first — pushReplacement disposes this screen
      context.pushReplacement('/product/${widget.barcode}');

      // Show success message on the NEW screen's scaffold via root messenger
      final snackMessage = _isNewProduct
          ? (creditsEarned > 0
                ? l10n.firstContributorWithCredits(creditsEarned)
                : l10n.firstContributorThanks)
          : l10n.savedSuccessfully;
      messenger.showSnackBar(
        SnackBar(
          content: Text(snackMessage),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: Duration(seconds: _isNewProduct ? 4 : 2),
        ),
      );
      return; // skip finally setState — screen is already disposed
    } catch (e) {
      debugPrint('[EditProduct] unexpected save error: $e');
      if (!mounted) return;
      if (e is SocketException) {
        _showMessage(l10n.saveFailedNetwork);
      } else {
        _showMessage(l10n.saveFailedDatabase);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<String?> _uploadImage(String userId) async {
    if (_selectedImage == null) return null;

    try {
      final fileSize = await _selectedImage!.length();
      debugPrint('[Upload] file: ${_selectedImage!.path}');
      debugPrint(
        '[Upload] size: $fileSize bytes (${(fileSize / 1024).toStringAsFixed(1)} KB)',
      );

      final ext = _selectedImage!.path.split('.').last;
      final safeExt = (ext.length > 5 || ext.contains(RegExp(r'[^a-zA-Z0-9]')))
          ? 'jpg'
          : ext;
      debugPrint('[Upload] extension: "$ext" → "$safeExt"');

      final sanitizedBarcode = widget.barcode.replaceAll(
        RegExp(r'[^a-zA-Z0-9]'),
        '',
      );
      final path = 'products/${sanitizedBarcode}_$userId.$safeExt';
      debugPrint('[Upload] storage path: "$path"');
      debugPrint(
        '[Upload] barcode: "${widget.barcode}" → sanitized: "$sanitizedBarcode"',
      );

      // Check file exists and is readable
      if (!await _selectedImage!.exists()) {
        debugPrint('[Upload] ERROR: file does not exist at path!');
        return null;
      }

      await Supabase.instance.client.storage
          .from('product-images')
          .upload(
            path,
            _selectedImage!,
            fileOptions: const FileOptions(upsert: true),
          );

      final publicUrl = Supabase.instance.client.storage
          .from('product-images')
          .getPublicUrl(path);

      debugPrint('[Upload] SUCCESS → $publicUrl');
      return publicUrl;
    } catch (e, stack) {
      debugPrint('[Upload] ERROR: $e');
      debugPrint('[Upload] stack: $stack');
      return null;
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Shown when the AI call failed. The message depends on the failure kind
  /// (quota / no connection / service down). Warning colour + longer display
  /// so the user notices that nothing was written to the form.
  void _showAiFailure(GeminiServiceException e) {
    if (!mounted) return;
    final kind = AiFailureKind.of(e);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              kind == AiFailureKind.network
                  ? Icons.wifi_off_rounded
                  : Icons.cloud_off_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(kind.message(context.l10n))),
          ],
        ),
        backgroundColor: const Color(0xFFFF9800),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 5),
      ),
    );
  }
}

enum _OcrTarget { ingredients, nutrition }

enum _OcrStage { preparingImage, sendingToAi, fillingForm }

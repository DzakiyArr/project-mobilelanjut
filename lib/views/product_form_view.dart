import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../main.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../view_models/product_view_model.dart';
import 'widgets/product_card.dart';

typedef ProductImagePicker =
    Future<({Uint8List bytes, String filename})?> Function();

/// Halaman form untuk menambah (`POST /products`) atau mengubah
/// (`PUT /products/{id}`) data produk (khusus Admin).
class ProductFormView extends StatefulWidget {
  const ProductFormView({
    super.key,
    required this.productViewModel,
    this.initialProduct,
    this.onPickImage,
  });

  final ProductViewModel productViewModel;
  final Product? initialProduct;
  final ProductImagePicker? onPickImage;

  bool get isEditing => initialProduct != null;

  @override
  State<ProductFormView> createState() => _ProductFormViewState();
}

class _ProductFormViewState extends State<ProductFormView> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _slugCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _descriptionCtrl;

  int? _categoryId;
  late bool _isActive;
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  bool _hasNewPickedImage = false;
  bool _removeExistingImage = false;

  List<DashboardCategoryOption> get _categoryOptions {
    final live = widget.productViewModel.categories;
    if (live.isNotEmpty) {
      return live
          .map((c) => DashboardCategoryOption(id: c.id, label: c.name))
          .toList(growable: false);
    }
    return kDashboardCategories
        .where((option) => option.id != null)
        .toList(growable: false);
  }

  bool get _hasVisibleImage {
    if (_pickedImageBytes != null && _pickedImageBytes!.isNotEmpty) return true;
    if (_removeExistingImage) return false;
    return widget.initialProduct?.hasImage ?? false;
  }

  @override
  void initState() {
    super.initState();
    final p = widget.initialProduct;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _slugCtrl = TextEditingController(text: p?.slug ?? '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _priceCtrl = TextEditingController(
      text: p != null
          ? (p.price == p.price.roundToDouble()
              ? p.price.round().toString()
              : p.price.toString())
          : '',
    );
    _stockCtrl = TextEditingController(
      text: p != null ? p.stock.toString() : '',
    );
    _weightCtrl = TextEditingController(
      text: p?.weight != null ? p!.weight!.toString() : '',
    );
    _descriptionCtrl = TextEditingController(text: p?.description ?? '');

    final initialCategoryId = p?.category?.id;
    final hasKnownCategory =
        _categoryOptions.any((c) => c.id == initialCategoryId);
    _categoryId =
        hasKnownCategory ? initialCategoryId : _categoryOptions.first.id;
    _isActive = p?.isActive ?? true;
    _pickedImageBytes = p?.localImageBytes;
    _pickedImageName = p?.localImageName;

    widget.productViewModel.clearActionFeedback(notify: false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _slugCtrl.dispose();
    _skuCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _weightCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<({Uint8List bytes, String filename})?> _defaultPickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    var filename = picked.name.trim();
    if (!filename.contains('.')) {
      final ext = switch (picked.mimeType?.toLowerCase()) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/jpeg' || 'image/jpg' => 'jpg',
        _ => '',
      };
      if (ext.isNotEmpty) {
        filename = '${filename.isEmpty ? 'produk' : filename}.$ext';
      }
    }
    return (bytes: bytes, filename: filename);
  }

  Future<void> _pickImage() async {
    if (widget.productViewModel.isSaving) return;
    final picker = widget.onPickImage ?? _defaultPickImage;
    final selected = await picker();
    if (selected == null || !mounted) return;

    final validationError = ProductService.validateImageFile(
      selected.bytes,
      selected.filename,
    );
    if (validationError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(validationError)));
      return;
    }

    setState(() {
      _pickedImageBytes = selected.bytes;
      _pickedImageName = selected.filename;
      _hasNewPickedImage = true;
      _removeExistingImage = false;
    });
  }

  void _clearImage() {
    if (widget.productViewModel.isSaving) return;
    setState(() {
      _pickedImageBytes = null;
      _pickedImageName = null;
      _hasNewPickedImage = false;
      _removeExistingImage = true;
    });
  }

  ProductRequest _buildCreateRequest() {
    final rawWeight = _weightCtrl.text.trim();
    final weight = rawWeight.isEmpty ? null : double.tryParse(rawWeight);
    final rawSlug = _slugCtrl.text.trim();
    final rawDesc = _descriptionCtrl.text.trim();

    return ProductRequest(
      categoryId: _categoryId,
      name: _nameCtrl.text.trim(),
      slug: rawSlug.isEmpty ? null : rawSlug,
      sku: _skuCtrl.text.trim(),
      description: rawDesc.isEmpty ? null : rawDesc,
      price: double.tryParse(_priceCtrl.text.trim()),
      stock: int.tryParse(_stockCtrl.text.trim()),
      weight: weight,
      isActive: _isActive,
      imageBytes: _pickedImageBytes,
      imageFilename: _pickedImageName,
    );
  }

  ProductRequest _buildUpdateRequest() {
    final prev = widget.initialProduct!;
    final nextName = _nameCtrl.text.trim();
    final nextSlug = _slugCtrl.text.trim();
    final nextSku = _skuCtrl.text.trim();
    final nextDesc = _descriptionCtrl.text.trim();
    final nextPrice = double.tryParse(_priceCtrl.text.trim());
    final nextStock = int.tryParse(_stockCtrl.text.trim());
    final rawWeight = _weightCtrl.text.trim();
    final nextWeight = rawWeight.isEmpty ? null : double.tryParse(rawWeight);

    return ProductRequest(
      categoryId: _categoryId != prev.category?.id ? _categoryId : null,
      name: nextName != prev.name ? nextName : null,
      slug: (nextSlug.isNotEmpty && nextSlug != prev.slug) ? nextSlug : null,
      sku: nextSku != (prev.sku ?? '') ? nextSku : null,
      description: nextDesc != (prev.description ?? '') ? nextDesc : null,
      price: (nextPrice != null && nextPrice != prev.price) ? nextPrice : null,
      stock: (nextStock != null && nextStock != prev.stock) ? nextStock : null,
      weight: nextWeight != prev.weight ? nextWeight : null,
      isActive: _isActive != prev.isActive ? _isActive : null,
      imageBytes: _hasNewPickedImage ? _pickedImageBytes : null,
      imageFilename: _hasNewPickedImage ? _pickedImageName : null,
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final vm = widget.productViewModel;
    final result = widget.isEditing
        ? await vm.updateProduct(
            id: widget.initialProduct!.id,
            request: _buildUpdateRequest(),
          )
        : await vm.createProduct(_buildCreateRequest());

    if (!mounted) return;
    if (result.product != null) {
      Navigator.of(context).pop(result.message);
    }
  }

  Widget _buildImagePreview(TextTheme textTheme) {
    if (_pickedImageBytes != null && _pickedImageBytes!.isNotEmpty) {
      return Image.memory(
        _pickedImageBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildEmptyImagePlaceholder(textTheme),
      );
    }

    if (!_removeExistingImage && (widget.initialProduct?.hasImage ?? false)) {
      return ProductThumbnail(
        product: widget.initialProduct!,
        iconCircleSize: 56,
        iconSize: 26,
      );
    }

    return _buildEmptyImagePlaceholder(textTheme);
  }

  Widget _buildEmptyImagePlaceholder(TextTheme textTheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppPalette.canvas,
            AppPalette.mint.withValues(alpha: 0.35),
          ],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppPalette.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppPalette.border),
            ),
            child: const Icon(
              Icons.add_photo_alternate_outlined,
              color: AppPalette.ink,
              size: 24,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Belum ada foto produk',
            style: textTheme.bodySmall?.copyWith(
              color: AppPalette.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Ketuk untuk memilih gambar (JPG, PNG, WEBP, maks. 2 MB)',
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: AppPalette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.productViewModel,
          builder: (context, _) {
            final vm = widget.productViewModel;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.isEditing ? 'Edit Produk' : 'Tambah Produk',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                                letterSpacing: -0.3,
                              ),
                            ),
                            TextButton(
                              onPressed: vm.isSaving
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              child: const Text(
                                'Batal',
                                style: TextStyle(
                                  color: AppPalette.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (vm.actionErrorMessage != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppPalette.errorBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              vm.actionErrorMessage!,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppPalette.errorInk,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const _SectionHeader('Informasi Produk'),
                        _FormCard(
                          children: [
                            _ProductInput(
                              label: 'Nama Produk',
                              controller: _nameCtrl,
                              hintText: 'Contoh: Samsung Galaxy A55',
                              errorText: vm.fieldError('name'),
                              validator: (v) {
                                final value = v?.trim() ?? '';
                                if (value.isEmpty) {
                                  return 'Nama produk wajib diisi';
                                }
                                if (value.length > 255) {
                                  return 'Nama maksimal 255 karakter';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Kategori',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppPalette.inkMuted,
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<int?>(
                              initialValue: _categoryId,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: AppPalette.canvas,
                                errorText: vm.fieldError('category_id'),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: AppPalette.ink,
                                    width: 1.3,
                                  ),
                                ),
                              ),
                              dropdownColor: AppPalette.surface,
                              items: _categoryOptions
                                  .map(
                                    (c) => DropdownMenuItem<int?>(
                                      value: c.id,
                                      child: Text(c.label),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: vm.isSaving
                                  ? null
                                  : (value) =>
                                      setState(() => _categoryId = value),
                            ),
                            const SizedBox(height: 14),
                            _ProductInput(
                              label: 'SKU',
                              controller: _skuCtrl,
                              hintText: 'Contoh: HP-SAM-A55-001',
                              errorText: vm.fieldError('sku'),
                              validator: (v) {
                                final value = v?.trim() ?? '';
                                if (value.isEmpty) return 'SKU wajib diisi';
                                if (value.length > 100) {
                                  return 'SKU maksimal 100 karakter';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _ProductInput(
                              label: 'Slug (Opsional)',
                              controller: _slugCtrl,
                              hintText: 'Otomatis dibuat dari nama bila kosong',
                              errorText: vm.fieldError('slug'),
                            ),
                            const SizedBox(height: 14),
                            _ProductInput(
                              label: 'Deskripsi (Opsional)',
                              controller: _descriptionCtrl,
                              hintText:
                                  'Jelaskan spesifikasi atau keunggulan produk',
                              errorText: vm.fieldError('description'),
                              maxLines: 3,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const _SectionHeader('Harga, Stok & Pengiriman'),
                        _FormCard(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _ProductInput(
                                    label: 'Harga (Rp)',
                                    controller: _priceCtrl,
                                    hintText: '5499000',
                                    errorText: vm.fieldError('price'),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    validator: (v) {
                                      final parsed =
                                          double.tryParse(v?.trim() ?? '');
                                      if (parsed == null || parsed < 0) {
                                        return 'Harga minimal 0';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _ProductInput(
                                    label: 'Stok',
                                    controller: _stockCtrl,
                                    hintText: '25',
                                    errorText: vm.fieldError('stock'),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    validator: (v) {
                                      final parsed =
                                          int.tryParse(v?.trim() ?? '');
                                      if (parsed == null || parsed < 0) {
                                        return 'Stok minimal 0';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _ProductInput(
                              label: 'Berat (Opsional)',
                              controller: _weightCtrl,
                              hintText: '0.213',
                              errorText: vm.fieldError('weight'),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              validator: (v) {
                                final value = v?.trim() ?? '';
                                if (value.isEmpty) return null;
                                final parsed = double.tryParse(value);
                                if (parsed == null || parsed < 0) {
                                  return 'Format berat tidak valid';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const _SectionHeader('Media & Status'),
                        _FormCard(
                          children: [
                            Text(
                              'Foto Produk',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppPalette.inkMuted,
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: vm.isSaving ? null : _pickImage,
                              child: Container(
                                height: 170,
                                decoration: BoxDecoration(
                                  color: AppPalette.canvas,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppPalette.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    _buildImagePreview(textTheme),
                                    if (_hasVisibleImage)
                                      Positioned(
                                        right: 10,
                                        bottom: 10,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppPalette.ink.withValues(
                                              alpha: 0.85,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.photo_camera_outlined,
                                                size: 13,
                                                color: AppPalette.mint,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                _pickedImageName != null &&
                                                        _pickedImageName!
                                                            .isNotEmpty
                                                    ? _pickedImageName!
                                                    : 'Foto tersimpan',
                                                style: textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: AppPalette.mint,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: vm.isSaving ? null : _pickImage,
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 42),
                                    ),
                                    icon: const Icon(
                                      Icons.photo_library_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _hasVisibleImage
                                          ? 'Ubah Gambar'
                                          : 'Pilih Gambar',
                                    ),
                                  ),
                                ),
                                if (_hasVisibleImage) ...[
                                  const SizedBox(width: 10),
                                  OutlinedButton.icon(
                                    onPressed: vm.isSaving ? null : _clearImage,
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 42),
                                      foregroundColor: AppPalette.errorInk,
                                      side: const BorderSide(
                                        color: AppPalette.errorInk,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Hapus'),
                                  ),
                                ],
                              ],
                            ),
                            if (vm.fieldError('image') != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                vm.fieldError('image')!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppPalette.errorInk,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Status Produk Aktif',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: AppPalette.ink,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _isActive
                                            ? 'Produk tampil di katalog pelanggan'
                                            : 'Produk disembunyikan dari katalog',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppPalette.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Switch.adaptive(
                                  value: _isActive,
                                  onChanged: vm.isSaving
                                      ? null
                                      : (value) =>
                                          setState(() => _isActive = value),
                                  activeTrackColor: AppPalette.ink,
                                  activeThumbColor: AppPalette.mint,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: vm.isSaving ? null : _save,
                          child: vm.isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppPalette.mint,
                                  ),
                                )
                              : Text(
                                  widget.isEditing
                                      ? 'Simpan Perubahan'
                                      : 'Simpan Produk',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppPalette.inkMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _ProductInput extends StatelessWidget {
  const _ProductInput({
    required this.label,
    required this.controller,
    this.hintText,
    this.errorText,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final String? errorText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: AppPalette.inkMuted,
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          maxLines: maxLines,
          style: textTheme.bodyMedium?.copyWith(
            color: AppPalette.ink,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            errorText: errorText,
            hintStyle: const TextStyle(color: AppPalette.inkMuted),
            filled: true,
            fillColor: AppPalette.canvas,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppPalette.ink, width: 1.3),
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../main.dart';
import '../models/product.dart';
import 'widgets/cart_badge_icon.dart';
import 'widgets/product_card.dart';

class ProductDetailView extends StatefulWidget {
  const ProductDetailView({
    super.key,
    required this.product,
    this.onFetchDetail,
    this.onAddToCart,
    this.onCartTap,
    this.cartListenable,
    this.cartCountBuilder,
  });

  final Product product;
  final Future<Product> Function(int id)? onFetchDetail;
  final void Function(Product product, int quantity)? onAddToCart;
  final VoidCallback? onCartTap;
  final Listenable? cartListenable;
  final int Function()? cartCountBuilder;

  @override
  State<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends State<ProductDetailView> {
  late Product _product;
  late int _quantity;
  bool _isRefreshing = false;
  bool _isFavorite = false;
  bool _isDescriptionExpanded = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _quantity = _product.isInStock ? 1 : 0;

    if (widget.onFetchDetail != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _refreshDetail(silent: true);
        }
      });
    }
  }

  Future<void> _refreshDetail({bool silent = false}) async {
    final fetch = widget.onFetchDetail;
    if (fetch == null || _isRefreshing) return;

    setState(() => _isRefreshing = true);
    try {
      final updated = await fetch(_product.id);
      if (!mounted) return;
      setState(() {
        _product = updated;
        if (!updated.isInStock) {
          _quantity = 0;
        } else if (_quantity < 1) {
          _quantity = 1;
        } else if (_quantity > updated.stock) {
          _quantity = updated.stock;
        }
      });
    } on ApiException catch (e) {
      if (!silent && mounted) {
        _showMessage(e.message);
      }
    } catch (_) {
      if (!silent && mounted) {
        _showMessage('Gagal memperbarui detail produk.');
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggleFavorite() {
    setState(() => _isFavorite = !_isFavorite);
    _showMessage(
      _isFavorite
          ? '${_product.name} disimpan ke favorit.'
          : '${_product.name} dihapus dari favorit.',
    );
  }

  void _handleCartTap() {
    if (widget.onCartTap != null) {
      widget.onCartTap!();
      return;
    }
    _showMessage('Fitur keranjang segera hadir.');
  }

  void _handleAddToCart() {
    if (!_product.isInStock || _quantity <= 0) return;
    if (widget.onAddToCart != null) {
      widget.onAddToCart!(_product, _quantity);
      return;
    }
    _showMessage(
      '$_quantity x ${_product.name} — fitur keranjang segera hadir.',
    );
  }

  void _decrementQuantity() {
    if (!_product.isInStock || _quantity <= 1) return;
    setState(() => _quantity--);
  }

  void _incrementQuantity() {
    if (!_product.isInStock || _quantity >= _product.stock) return;
    setState(() => _quantity++);
  }

  void _openImagePreview() {
    final imageUrl = _product.resolvedImageUrl;
    if (imageUrl == null || imageUrl.isEmpty) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppPalette.surface,
          insetPadding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(dialogContext)
                            .textTheme
                            .titleSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppPalette.ink,
                            ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      tooltip: 'Tutup',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppPalette.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: InteractiveViewer(
                      minScale: 1,
                      maxScale: 3.5,
                      child: ProductThumbnail(
                        product: _product,
                        iconCircleSize: 72,
                        iconSize: 34,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoryName = _product.category?.name.trim() ?? '';
    final description = _product.description?.trim() ?? '';
    final hasDescription = description.isNotEmpty;
    final isLongDescription = description.length > 220;
    final skuText = (_product.sku?.trim().isNotEmpty ?? false)
        ? _product.sku!.trim()
        : '-';
    final hasImage =
        _product.resolvedImageUrl != null && _product.resolvedImageUrl!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      appBar: AppBar(
        backgroundColor: AppPalette.canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded, color: AppPalette.ink),
        ),
        title: Text(
          'Detail Produk',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppPalette.ink,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _toggleFavorite,
            tooltip: _isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
            icon: Icon(
              _isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _isFavorite ? AppPalette.errorInk : AppPalette.ink,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: widget.cartListenable != null
                ? ListenableBuilder(
                    listenable: widget.cartListenable!,
                    builder: (context, _) => CartBadgeIcon(
                      onPressed: _handleCartTap,
                      count: widget.cartCountBuilder?.call() ?? 0,
                    ),
                  )
                : CartBadgeIcon(
                    onPressed: _handleCartTap,
                    count: widget.cartCountBuilder?.call() ?? 0,
                  ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppPalette.ink,
        backgroundColor: AppPalette.mint,
        onRefresh: () => _refreshDetail(silent: false),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isRefreshing)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: LinearProgressIndicator(
                        minHeight: 2.5,
                        color: AppPalette.ink,
                        backgroundColor: AppPalette.mint,
                      ),
                    ),

                  // Product Image Showcase Card
                  GestureDetector(
                    onTap: hasImage ? _openImagePreview : null,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppPalette.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppPalette.border),
                      ),
                      child: Stack(
                        children: [
                          AspectRatio(
                            aspectRatio: 1.08,
                            child: Hero(
                              tag: 'product-image-${_product.id}',
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: ProductThumbnail(
                                  product: _product,
                                  iconCircleSize: 72,
                                  iconSize: 34,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: _StockBadge(product: _product),
                          ),
                          if (hasImage)
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppPalette.surface.withValues(
                                    alpha: 0.9,
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppPalette.border),
                                ),
                                child: const Icon(
                                  Icons.zoom_out_map_rounded,
                                  size: 16,
                                  color: AppPalette.ink,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Title, Category, Price & Highlights Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppPalette.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppPalette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (categoryName.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppPalette.mint.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppPalette.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      productCategoryIcon(
                                        _product.category?.id,
                                      ),
                                      size: 14,
                                      color: AppPalette.ink,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      categoryName,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: AppPalette.ink,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const Spacer(),
                            _AvailabilityPill(product: _product),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _product.name,
                          style: textTheme.headlineSmall?.copyWith(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink,
                            height: 1.25,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _product.formattedPrice,
                          style: textTheme.headlineSmall?.copyWith(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppPalette.ink,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MetaChip(
                              icon: Icons.qr_code_2_rounded,
                              label: 'SKU: $skuText',
                            ),
                            if (_product.weight != null && _product.weight! > 0)
                              _MetaChip(
                                icon: Icons.scale_outlined,
                                label: 'Berat: ${_product.formattedWeight}',
                              ),
                            _MetaChip(
                              icon: Icons.inventory_2_outlined,
                              label: _product.isInStock
                                  ? 'Stok: ${_product.stock} unit'
                                  : 'Stok habis',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Description Section
                  _SectionLabel(title: 'Deskripsi Produk'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppPalette.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppPalette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasDescription
                              ? description
                              : 'Belum ada deskripsi untuk produk ini.',
                          maxLines:
                              isLongDescription && !_isDescriptionExpanded
                                  ? 4
                                  : null,
                          overflow:
                              isLongDescription && !_isDescriptionExpanded
                                  ? TextOverflow.ellipsis
                                  : null,
                          style: textTheme.bodyMedium?.copyWith(
                            color: hasDescription
                                ? AppPalette.ink
                                : AppPalette.inkMuted,
                            height: 1.55,
                          ),
                        ),
                        if (isLongDescription) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _isDescriptionExpanded =
                                    !_isDescriptionExpanded;
                              });
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: AppPalette.ink,
                            ),
                            child: Text(
                              _isDescriptionExpanded
                                  ? 'Tampilkan lebih sedikit'
                                  : 'Baca selengkapnya',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Specifications Section
                  _SectionLabel(title: 'Spesifikasi Produk'),
                  _SpecificationCard(
                    rows: [
                      ('Kategori', categoryName.isNotEmpty ? categoryName : '-'),
                      ('SKU', skuText),
                      (
                        'Stok Tersedia',
                        _product.isInStock ? '${_product.stock} unit' : 'Habis',
                      ),
                      ('Berat', _product.formattedWeight),
                      ('Status', _product.isActive ? 'Aktif' : 'Tidak Aktif'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _BottomPurchaseBar(
        product: _product,
        quantity: _quantity,
        onDecrement: _decrementQuantity,
        onIncrement: _incrementQuantity,
        onAddToCart: _handleAddToCart,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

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

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final outOfStock = !product.isInStock;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: outOfStock
            ? AppPalette.errorBg
            : AppPalette.ink.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        outOfStock ? 'Habis' : 'Stok ${product.stock}',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: outOfStock ? AppPalette.errorInk : AppPalette.mint,
            ),
      ),
    );
  }
}

class _AvailabilityPill extends StatelessWidget {
  const _AvailabilityPill({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final outOfStock = !product.isInStock;
    final lowStock = product.isInStock && product.stock <= 5;

    final Color bg;
    final Color fg;
    final String label;

    if (outOfStock) {
      bg = AppPalette.errorBg;
      fg = AppPalette.errorInk;
      label = 'Stok Habis';
    } else if (lowStock) {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFFB45309);
      label = 'Stok Terbatas';
    } else {
      bg = AppPalette.canvas;
      fg = AppPalette.ink;
      label = 'Tersedia';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppPalette.inkMuted),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppPalette.ink,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _SpecificationCard extends StatelessWidget {
  const _SpecificationCard({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      rows[i].$1,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppPalette.inkMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      rows[i].$2,
                      textAlign: TextAlign.right,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppPalette.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1)
              const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: AppPalette.canvas,
              ),
          ],
        ],
      ),
    );
  }
}

class _BottomPurchaseBar extends StatelessWidget {
  const _BottomPurchaseBar({
    required this.product,
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
    required this.onAddToCart,
  });

  final Product product;
  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final inStock = product.isInStock;
    final subtotal = Product.formatRupiah(product.price * quantity);

    return Container(
      decoration: const BoxDecoration(
        color: AppPalette.surface,
        border: Border(top: BorderSide(color: AppPalette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Subtotal',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppPalette.inkMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              inStock ? subtotal : 'Rp 0',
                              style: textTheme.titleMedium?.copyWith(
                                color: AppPalette.ink,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: AppPalette.canvas,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppPalette.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed:
                                  inStock && quantity > 1 ? onDecrement : null,
                              tooltip: 'Kurangi jumlah',
                              constraints: const BoxConstraints(
                                minWidth: 38,
                                minHeight: 38,
                              ),
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.remove_rounded, size: 18),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: Text(
                                '$quantity',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppPalette.ink,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: inStock && quantity < product.stock
                                  ? onIncrement
                                  : null,
                              tooltip: 'Tambah jumlah',
                              constraints: const BoxConstraints(
                                minWidth: 38,
                                minHeight: 38,
                              ),
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.add_rounded, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: inStock ? onAddToCart : null,
                    icon: Icon(
                      inStock
                          ? Icons.add_shopping_cart_rounded
                          : Icons.remove_shopping_cart_outlined,
                      size: 19,
                    ),
                    label: Text(inStock ? 'Tambah ke Keranjang' : 'Stok Habis'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
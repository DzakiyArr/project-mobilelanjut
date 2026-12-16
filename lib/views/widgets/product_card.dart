import 'package:material_ui/material_ui.dart';
import '../../main.dart';
import '../../models/product.dart';
import 'product_network_image.dart';

IconData productCategoryIcon(int? categoryId) => switch (categoryId) {
      1 => Icons.devices_other_rounded,
      2 => Icons.checkroom_rounded,
      3 => Icons.chair_outlined,
      4 => Icons.watch_outlined,
      5 => Icons.sports_soccer_outlined,
      6 => Icons.light_outlined,
      _ => Icons.shopping_bag_outlined,
    };

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoryName = product.category?.name.trim() ?? '';

    return Material(
      color: AppPalette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.border),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Hero(
                        tag: 'product-image-${product.id}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: ProductThumbnail(product: product),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _StatusBadge(product: product),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (categoryName.isNotEmpty) ...[
                Text(
                  categoryName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppPalette.inkMuted,
                    fontWeight: FontWeight.w500,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppPalette.ink,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.formattedPrice,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  color: AppPalette.ink,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final outOfStock = !product.isInStock;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: outOfStock
            ? AppPalette.errorBg
            : AppPalette.ink.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        outOfStock ? 'Habis' : 'Stok ${product.stock}',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: outOfStock ? AppPalette.errorInk : AppPalette.mint,
            ),
      ),
    );
  }
}

class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({
    super.key,
    required this.product,
    this.iconCircleSize = 48,
    this.iconSize = 24,
  });

  final Product product;
  final double iconCircleSize;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final url = product.resolvedImageUrl;
    final fallback = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppPalette.canvas,
            AppPalette.mint.withValues(alpha: 0.45),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: iconCircleSize,
            height: iconCircleSize,
            decoration: BoxDecoration(
              color: AppPalette.surface.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              border: Border.all(color: AppPalette.border),
            ),
            child: Icon(
              productCategoryIcon(product.category?.id),
              color: AppPalette.ink,
              size: iconSize,
            ),
          ),
        ],
      ),
    );

    final localBytes = product.localImageBytes;
    if (localBytes != null && localBytes.isNotEmpty) {
      return Container(
        color: AppPalette.canvas,
        child: Image.memory(
          localBytes,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }

    if (url == null || url.isEmpty) {
      return fallback;
    }

    return buildProductNetworkImage(
      url: url,
      isSvg: product.isSvgImage,
      fallback: fallback,
    );
  }
}
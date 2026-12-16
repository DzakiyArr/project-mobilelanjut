import 'product.dart';

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? fallback;
}

double _parseDouble(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse('${value ?? ''}') ?? fallback;
}

/// Model item produk di dalam keranjang pembelian.
class CartItem {
  const CartItem({
    required this.product,
    this.cartItemId,
    this.quantity = 1,
    this.isSelected = true,
  });

  final int? cartItemId;
  final Product product;
  final int quantity;
  final bool isSelected;

  int get id => product.id;

  double get subtotal => product.price * quantity;

  String get formattedSubtotal => Product.formatRupiah(subtotal);

  CartItem copyWith({
    int? cartItemId,
    Product? product,
    int? quantity,
    bool? isSelected,
  }) {
    return CartItem(
      cartItemId: cartItemId ?? this.cartItemId,
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  /// Parses an item entry from `/cart` API responses.
  factory CartItem.fromApiJson(
    Map<String, dynamic> json, {
    Product? existingProduct,
    bool isSelected = true,
  }) {
    final rawProduct = json['product'];
    final productMap = rawProduct is Map<String, dynamic>
        ? Map<String, dynamic>.from(rawProduct)
        : <String, dynamic>{};

    final itemPrice = _parseDouble(
      json['price'],
      fallback: existingProduct?.price ?? 0,
    );
    if (productMap['price'] == null) {
      productMap['price'] = itemPrice;
    }
    if (productMap['stock'] == null) {
      productMap['stock'] = existingProduct?.stock ?? 999999;
    }
    if (productMap['slug'] == null && existingProduct != null) {
      productMap['slug'] = existingProduct.slug;
    }

    final parsedProduct = Product.fromJson(productMap);
    final mergedProduct = existingProduct != null
        ? existingProduct.copyWith(
            name: parsedProduct.name.isNotEmpty
                ? parsedProduct.name
                : existingProduct.name,
            sku: parsedProduct.sku ?? existingProduct.sku,
            price: parsedProduct.price > 0
                ? parsedProduct.price
                : existingProduct.price,
            imageUrl: parsedProduct.imageUrl ?? existingProduct.imageUrl,
            isActive: parsedProduct.isActive,
          )
        : parsedProduct;

    final rawCartItemId = json['id'];
    return CartItem(
      cartItemId: rawCartItemId == null ? null : _parseInt(rawCartItemId),
      product: mergedProduct,
      quantity: _parseInt(json['quantity'], fallback: 1),
      isSelected: isSelected,
    );
  }
}

/// Response payload from Mola Store Cart endpoints (`/cart`, `/cart/items`).
class CartData {
  const CartData({
    required this.id,
    required this.status,
    required this.totalItems,
    required this.totalPrice,
    required this.items,
  });

  final int id;
  final String status;
  final int totalItems;
  final double totalPrice;
  final List<CartItem> items;

  factory CartData.fromApiJson(
    Map<String, dynamic> json, {
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) {
    final rawData = json['data'];
    if (rawData is! Map<String, dynamic>) {
      throw const FormatException('Format respons keranjang tidak valid.');
    }

    final rawItems = rawData['items'];
    final items = <CartItem>[];
    if (rawItems is List) {
      for (final entry in rawItems.whereType<Map<String, dynamic>>()) {
        final rawProduct = entry['product'];
        final productId = rawProduct is Map<String, dynamic>
            ? _parseInt(rawProduct['id'])
            : 0;
        items.add(
          CartItem.fromApiJson(
            entry,
            existingProduct: existingProductsById?[productId],
            isSelected: selectionByProductId?[productId] ?? true,
          ),
        );
      }
    }

    return CartData(
      id: _parseInt(rawData['id']),
      status: (rawData['status'] as String?) ?? 'active',
      totalItems: _parseInt(rawData['total_items']),
      totalPrice: _parseDouble(rawData['total_price']),
      items: items,
    );
  }
}

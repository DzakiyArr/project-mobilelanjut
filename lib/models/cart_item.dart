import 'product.dart';

/// Model item produk di dalam keranjang pembelian.
class CartItem {
  const CartItem({
    required this.product,
    this.quantity = 1,
    this.isSelected = true,
  });

  final Product product;
  final int quantity;
  final bool isSelected;

  int get id => product.id;

  double get subtotal => product.price * quantity;

  String get formattedSubtotal => Product.formatRupiah(subtotal);

  CartItem copyWith({
    Product? product,
    int? quantity,
    bool? isSelected,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}

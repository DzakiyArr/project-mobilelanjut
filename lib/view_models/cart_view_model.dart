import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/product.dart';

/// ViewModel untuk mengelola state keranjang pembelian secara lokal.
class CartViewModel extends ChangeNotifier {
  CartViewModel({List<CartItem>? initialItems})
      : _items = List<CartItem>.of(initialItems ?? const <CartItem>[]);

  List<CartItem> _items;

  List<CartItem> get items => List<CartItem>.unmodifiable(_items);

  int get itemCount => _items.length;

  int get totalQuantity =>
      _items.fold<int>(0, (sum, item) => sum + item.quantity);

  List<CartItem> get selectedItems =>
      _items.where((item) => item.isSelected).toList(growable: false);

  bool get allSelected =>
      _items.isNotEmpty && _items.every((item) => item.isSelected);

  int get selectedQuantity =>
      selectedItems.fold<int>(0, (sum, item) => sum + item.quantity);

  double get selectedTotalPrice =>
      selectedItems.fold<double>(0, (sum, item) => sum + item.subtotal);

  String get formattedSelectedTotal =>
      Product.formatRupiah(selectedTotalPrice);

  /// Menambahkan produk ke keranjang (atau menambah jumlah jika sudah ada).
  /// Mengembalikan jumlah akhir item tersebut di keranjang.
  int addProduct(Product product, {int quantity = 1}) {
    if (!product.isInStock || quantity <= 0) return 0;

    final index = _items.indexWhere((item) => item.id == product.id);
    if (index != -1) {
      final current = _items[index];
      final nextQty = (current.quantity + quantity).clamp(1, product.stock);
      _items[index] = current.copyWith(
        product: product,
        quantity: nextQty,
        isSelected: true,
      );
      notifyListeners();
      return nextQty;
    }

    final initialQty = quantity.clamp(1, product.stock);
    _items.add(CartItem(product: product, quantity: initialQty));
    notifyListeners();
    return initialQty;
  }

  void toggleAll(bool selected) {
    _items = _items
        .map((item) => item.copyWith(isSelected: selected))
        .toList();
    notifyListeners();
  }

  void toggleItem(int productId, bool selected) {
    _items = _items
        .map(
          (item) =>
              item.id == productId ? item.copyWith(isSelected: selected) : item,
        )
        .toList();
    notifyListeners();
  }

  /// Menambah jumlah item sebanyak 1. Mengembalikan `false` jika sudah
  /// mencapai batas stok produk.
  bool incrementQuantity(int productId) {
    final index = _items.indexWhere((item) => item.id == productId);
    if (index == -1) return false;

    final current = _items[index];
    if (current.quantity >= current.product.stock) return false;

    _items[index] = current.copyWith(quantity: current.quantity + 1);
    notifyListeners();
    return true;
  }

  /// Mengurangi jumlah item sebanyak 1. Jika jumlah menjadi 0, item dihapus
  /// dan dikembalikan agar pemanggil dapat menawarkan aksi *Urungkan*.
  CartItem? decrementQuantity(int productId) {
    final index = _items.indexWhere((item) => item.id == productId);
    if (index == -1) return null;

    final current = _items[index];
    if (current.quantity <= 1) {
      final removed = _items.removeAt(index);
      notifyListeners();
      return removed;
    }

    _items[index] = current.copyWith(quantity: current.quantity - 1);
    notifyListeners();
    return null;
  }

  ({int index, CartItem item})? removeItem(int productId) {
    final index = _items.indexWhere((item) => item.id == productId);
    if (index == -1) return null;

    final removed = _items.removeAt(index);
    notifyListeners();
    return (index: index, item: removed);
  }

  void restoreItem(int index, CartItem item) {
    final existing = _items.indexWhere((e) => e.id == item.id);
    if (existing != -1) {
      _items[existing] = item;
    } else {
      final safeIndex = index.clamp(0, _items.length);
      _items.insert(safeIndex, item);
    }
    notifyListeners();
  }

  List<CartItem> removeSelected() {
    final snapshot = List<CartItem>.of(_items);
    _items.removeWhere((item) => item.isSelected);
    notifyListeners();
    return snapshot;
  }

  void restoreAll(List<CartItem> snapshot) {
    _items = List<CartItem>.of(snapshot);
    notifyListeners();
  }
}

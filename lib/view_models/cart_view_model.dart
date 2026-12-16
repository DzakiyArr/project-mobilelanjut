import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../repositories/cart_repository.dart';

/// ViewModel untuk mengelola state keranjang pembelian (lokal + sinkronisasi Cart API).
class CartViewModel extends ChangeNotifier {
  CartViewModel({
    this._repository,
    List<CartItem>? initialItems,
  }) : _items = List<CartItem>.of(initialItems ?? const <CartItem>[]) {
    for (final item in _items) {
      _productCache[item.id] = item.product;
    }
  }

  final CartRepository? _repository;
  final Map<int, Product> _productCache = <int, Product>{};

  List<CartItem> _items;
  int? _cartId;
  bool _isLoading = false;
  bool _isSyncing = false;
  String? _errorMessage;

  List<CartItem> get items => List<CartItem>.unmodifiable(_items);

  int? get cartId => _cartId;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get errorMessage => _errorMessage;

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

  void clearError({bool notify = true}) {
    if (_errorMessage == null) return;
    _errorMessage = null;
    if (notify) notifyListeners();
  }

  Map<int, bool> get _selectionMap => <int, bool>{
        for (final item in _items) item.id: item.isSelected,
      };

  void _applyCartData(CartData cart) {
    _cartId = cart.id;
    _items = List<CartItem>.of(cart.items);
    for (final item in _items) {
      _productCache[item.id] = item.product;
    }
  }

  /// Fetches active cart from `GET /cart` when authenticated.
  Future<void> loadCart() async {
    final repo = _repository;
    if (repo == null) return;
    if (!await repo.hasToken()) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cart = await repo.getCart(
        existingProductsById: _productCache,
        selectionByProductId: _selectionMap,
      );
      _applyCartData(cart);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        _items = <CartItem>[];
        _cartId = null;
      } else {
        _errorMessage = e.message;
      }
    } on FormatException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat keranjang.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears local cart state (e.g. on logout) without calling `DELETE /cart`.
  void clearLocalCart({bool notify = true}) {
    _items = <CartItem>[];
    _cartId = null;
    _errorMessage = null;
    if (notify) notifyListeners();
  }

  /// Clears all items from the active cart (`DELETE /cart`).
  Future<bool> clearCart() async {
    final snapshot = List<CartItem>.of(_items);
    _items = <CartItem>[];
    _errorMessage = null;
    notifyListeners();

    final repo = _repository;
    if (repo == null || !await repo.hasToken()) return true;

    _isSyncing = true;
    notifyListeners();
    try {
      final res = await repo.clearCart();
      _applyCartData(res.cart);
      return true;
    } on ApiException catch (e) {
      _items = snapshot;
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _items = snapshot;
      _errorMessage = 'Gagal mengosongkan keranjang.';
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Menambahkan produk ke keranjang (atau menambah jumlah jika sudah ada).
  /// Mengembalikan jumlah akhir item tersebut di keranjang.
  int addProduct(Product product, {int quantity = 1}) {
    if (!product.isInStock || quantity <= 0) return 0;

    _productCache[product.id] = product;
    _errorMessage = null;
    final snapshot = List<CartItem>.of(_items);

    final index = _items.indexWhere((item) => item.id == product.id);
    final int nextQty;
    if (index != -1) {
      final current = _items[index];
      nextQty = (current.quantity + quantity).clamp(1, product.stock);
      _items[index] = current.copyWith(
        product: product,
        quantity: nextQty,
        isSelected: true,
      );
    } else {
      nextQty = quantity.clamp(1, product.stock);
      _items.add(CartItem(product: product, quantity: nextQty));
    }
    notifyListeners();

    if (_repository != null) {
      unawaited(_syncAddItem(product.id, quantity, snapshot));
    }
    return nextQty;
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

    final snapshot = List<CartItem>.of(_items);
    final nextQty = current.quantity + 1;
    _items[index] = current.copyWith(quantity: nextQty);
    _errorMessage = null;
    notifyListeners();

    if (_repository != null) {
      unawaited(_syncUpdateQuantity(current, nextQty, snapshot));
    }
    return true;
  }

  /// Mengurangi jumlah item sebanyak 1. Jika jumlah menjadi 0, item dihapus
  /// dan dikembalikan agar pemanggil dapat menawarkan aksi *Urungkan*.
  CartItem? decrementQuantity(int productId) {
    final index = _items.indexWhere((item) => item.id == productId);
    if (index == -1) return null;

    final snapshot = List<CartItem>.of(_items);
    final current = _items[index];
    _errorMessage = null;

    if (current.quantity <= 1) {
      final removed = _items.removeAt(index);
      notifyListeners();
      if (_repository != null && removed.cartItemId != null) {
        unawaited(_syncRemoveItem(removed.cartItemId!, snapshot));
      }
      return removed;
    }

    final nextQty = current.quantity - 1;
    _items[index] = current.copyWith(quantity: nextQty);
    notifyListeners();
    if (_repository != null) {
      unawaited(_syncUpdateQuantity(current, nextQty, snapshot));
    }
    return null;
  }

  ({int index, CartItem item})? removeItem(int productId) {
    final index = _items.indexWhere((item) => item.id == productId);
    if (index == -1) return null;

    final snapshot = List<CartItem>.of(_items);
    final removed = _items.removeAt(index);
    _errorMessage = null;
    notifyListeners();

    if (_repository != null && removed.cartItemId != null) {
      unawaited(_syncRemoveItem(removed.cartItemId!, snapshot));
    }
    return (index: index, item: removed);
  }

  void restoreItem(int index, CartItem item) {
    final snapshot = List<CartItem>.of(_items);
    _productCache[item.id] = item.product;
    final existing = _items.indexWhere((e) => e.id == item.id);
    if (existing != -1) {
      _items[existing] = item;
    } else {
      final safeIndex = index.clamp(0, _items.length);
      _items.insert(safeIndex, item);
    }
    _errorMessage = null;
    notifyListeners();

    if (_repository != null) {
      unawaited(_syncAddItem(item.id, item.quantity, snapshot));
    }
  }

  List<CartItem> removeSelected() {
    final snapshot = List<CartItem>.of(_items);
    final toRemove = _items.where((item) => item.isSelected).toList();
    if (toRemove.isEmpty) return snapshot;

    _items.removeWhere((item) => item.isSelected);
    _errorMessage = null;
    notifyListeners();

    if (_repository != null) {
      unawaited(_syncRemoveSelected(toRemove, snapshot));
    }
    return snapshot;
  }

  void restoreAll(List<CartItem> snapshot) {
    final currentSnapshot = List<CartItem>.of(_items);
    final existingIds = _items.map((e) => e.id).toSet();
    final toRestore =
        snapshot.where((item) => !existingIds.contains(item.id)).toList();

    _items = List<CartItem>.of(snapshot);
    for (final item in _items) {
      _productCache[item.id] = item.product;
    }
    _errorMessage = null;
    notifyListeners();

    if (_repository != null && toRestore.isNotEmpty) {
      unawaited(_syncRestoreItems(toRestore, currentSnapshot));
    }
  }

  Future<void> _syncAddItem(
    int productId,
    int quantity,
    List<CartItem> rollbackSnapshot,
  ) async {
    final repo = _repository;
    if (repo == null || !await repo.hasToken()) return;

    _isSyncing = true;
    notifyListeners();
    try {
      final res = await repo.addItem(
        productId: productId,
        quantity: quantity,
        existingProductsById: _productCache,
        selectionByProductId: _selectionMap,
      );
      _applyCartData(res.cart);
    } on ApiException catch (e) {
      _items = rollbackSnapshot;
      _errorMessage = e.message;
    } catch (_) {
      _items = rollbackSnapshot;
      _errorMessage = 'Gagal menambahkan produk ke keranjang.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _syncUpdateQuantity(
    CartItem current,
    int nextQty,
    List<CartItem> rollbackSnapshot,
  ) async {
    final repo = _repository;
    if (repo == null || !await repo.hasToken()) return;

    _isSyncing = true;
    notifyListeners();
    try {
      if (current.cartItemId == null) {
        final delta = nextQty - current.quantity;
        if (delta > 0) {
          final res = await repo.addItem(
            productId: current.id,
            quantity: delta,
            existingProductsById: _productCache,
            selectionByProductId: _selectionMap,
          );
          _applyCartData(res.cart);
        }
      } else {
        final res = await repo.updateItemQuantity(
          cartItemId: current.cartItemId!,
          quantity: nextQty,
          existingProductsById: _productCache,
          selectionByProductId: _selectionMap,
        );
        if (res.cart.items.isNotEmpty || res.cart.totalItems == 0) {
          _applyCartData(res.cart);
        } else {
          // Some backends omit `items` on PUT /cart/items/{id}; refresh from GET /cart.
          final refreshed = await repo.getCart(
            existingProductsById: _productCache,
            selectionByProductId: _selectionMap,
          );
          _applyCartData(refreshed);
        }
      }
    } on ApiException catch (e) {
      _items = rollbackSnapshot;
      _errorMessage = e.message;
    } catch (_) {
      _items = rollbackSnapshot;
      _errorMessage = 'Gagal memperbarui jumlah produk.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _syncRemoveItem(
    int cartItemId,
    List<CartItem> rollbackSnapshot,
  ) async {
    final repo = _repository;
    if (repo == null || !await repo.hasToken()) return;

    _isSyncing = true;
    notifyListeners();
    try {
      final res = await repo.removeItem(
        cartItemId: cartItemId,
        existingProductsById: _productCache,
        selectionByProductId: _selectionMap,
      );
      _applyCartData(res.cart);
    } on ApiException catch (e) {
      _items = rollbackSnapshot;
      _errorMessage = e.message;
    } catch (_) {
      _items = rollbackSnapshot;
      _errorMessage = 'Gagal menghapus produk dari keranjang.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _syncRemoveSelected(
    List<CartItem> toRemove,
    List<CartItem> rollbackSnapshot,
  ) async {
    final repo = _repository;
    if (repo == null || !await repo.hasToken()) return;

    _isSyncing = true;
    notifyListeners();
    try {
      if (toRemove.length == rollbackSnapshot.length) {
        final res = await repo.clearCart();
        _applyCartData(res.cart);
      } else {
        CartData? latest;
        for (final item in toRemove) {
          if (item.cartItemId == null) continue;
          final res = await repo.removeItem(
            cartItemId: item.cartItemId!,
            existingProductsById: _productCache,
            selectionByProductId: _selectionMap,
          );
          latest = res.cart;
        }
        if (latest != null) {
          _applyCartData(latest);
        }
      }
    } on ApiException catch (e) {
      _items = rollbackSnapshot;
      _errorMessage = e.message;
    } catch (_) {
      _items = rollbackSnapshot;
      _errorMessage = 'Gagal menghapus produk terpilih.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _syncRestoreItems(
    List<CartItem> toRestore,
    List<CartItem> rollbackSnapshot,
  ) async {
    final repo = _repository;
    if (repo == null || !await repo.hasToken()) return;

    _isSyncing = true;
    notifyListeners();
    try {
      CartData? latest;
      for (final item in toRestore) {
        final res = await repo.addItem(
          productId: item.id,
          quantity: item.quantity,
          existingProductsById: _productCache,
          selectionByProductId: _selectionMap,
        );
        latest = res.cart;
      }
      if (latest != null) {
        _applyCartData(latest);
      }
    } on ApiException catch (e) {
      _items = rollbackSnapshot;
      _errorMessage = e.message;
    } catch (_) {
      _items = rollbackSnapshot;
      _errorMessage = 'Gagal mengembalikan produk ke keranjang.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}

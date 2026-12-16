import '../core/api_client.dart';
import '../models/cart_item.dart';
import '../models/product.dart';

/// Service calling Mola Store Cart REST endpoints (`/cart`, `/cart/items`).
class CartService {
  CartService({required this._apiClient});

  final ApiClient _apiClient;

  /// `GET /cart` with `api-key` + `Authorization: Bearer {token}`.
  Future<CartData> getCart(
    String token, {
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) async {
    final json = await _apiClient.get('/cart', token: token);
    return CartData.fromApiJson(
      json,
      existingProductsById: existingProductsById,
      selectionByProductId: selectionByProductId,
    );
  }

  /// `POST /cart/items` with `product_id` and `quantity`.
  Future<({CartData cart, String message})> addItem({
    required String token,
    required int productId,
    required int quantity,
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) async {
    final json = await _apiClient.post(
      '/cart/items',
      token: token,
      body: <String, dynamic>{
        'product_id': productId,
        'quantity': quantity,
      },
    );
    return (
      cart: CartData.fromApiJson(
        json,
        existingProductsById: existingProductsById,
        selectionByProductId: selectionByProductId,
      ),
      message: (json['message'] as String?) ??
          'Produk berhasil ditambahkan ke keranjang.',
    );
  }

  /// `PUT /cart/items/{id}` to update cart item quantity.
  Future<({CartData cart, String message})> updateItemQuantity({
    required String token,
    required int cartItemId,
    required int quantity,
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) async {
    final json = await _apiClient.put(
      '/cart/items/$cartItemId',
      token: token,
      body: <String, dynamic>{'quantity': quantity},
    );
    return (
      cart: CartData.fromApiJson(
        json,
        existingProductsById: existingProductsById,
        selectionByProductId: selectionByProductId,
      ),
      message: (json['message'] as String?) ??
          'Jumlah produk berhasil diperbarui.',
    );
  }

  /// `DELETE /cart/items/{id}` to remove a single item from cart.
  Future<({CartData cart, String message})> removeItem({
    required String token,
    required int cartItemId,
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) async {
    final json = await _apiClient.delete(
      '/cart/items/$cartItemId',
      token: token,
    );
    return (
      cart: CartData.fromApiJson(
        json,
        existingProductsById: existingProductsById,
        selectionByProductId: selectionByProductId,
      ),
      message: (json['message'] as String?) ??
          'Produk berhasil dihapus dari keranjang.',
    );
  }

  /// `DELETE /cart` to clear all items from the active cart.
  Future<({CartData cart, String message})> clearCart(String token) async {
    final json = await _apiClient.delete('/cart', token: token);
    return (
      cart: CartData.fromApiJson(json),
      message:
          (json['message'] as String?) ?? 'Keranjang berhasil dikosongkan.',
    );
  }
}

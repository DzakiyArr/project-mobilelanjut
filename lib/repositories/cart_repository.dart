import '../core/api_client.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import '../services/cart_service.dart';
import 'profile_repository.dart' show TokenStorage;

/// Repository coordinating token storage and Cart REST API calls.
class CartRepository {
  CartRepository({
    required this._service,
    required this._tokenStorage,
  });

  final CartService _service;
  final TokenStorage _tokenStorage;

  Future<bool> hasToken() async {
    final token = await _tokenStorage.readToken();
    return token != null && token.trim().isNotEmpty;
  }

  Future<String> _requireToken() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.trim().isEmpty) {
      throw const ApiException(
        'Silakan login untuk menggunakan keranjang.',
        statusCode: 401,
      );
    }
    return token.trim();
  }

  Future<CartData> getCart({
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) async {
    final token = await _requireToken();
    return _service.getCart(
      token,
      existingProductsById: existingProductsById,
      selectionByProductId: selectionByProductId,
    );
  }

  Future<({CartData cart, String message})> addItem({
    required int productId,
    required int quantity,
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) async {
    final token = await _requireToken();
    return _service.addItem(
      token: token,
      productId: productId,
      quantity: quantity,
      existingProductsById: existingProductsById,
      selectionByProductId: selectionByProductId,
    );
  }

  Future<({CartData cart, String message})> updateItemQuantity({
    required int cartItemId,
    required int quantity,
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) async {
    final token = await _requireToken();
    return _service.updateItemQuantity(
      token: token,
      cartItemId: cartItemId,
      quantity: quantity,
      existingProductsById: existingProductsById,
      selectionByProductId: selectionByProductId,
    );
  }

  Future<({CartData cart, String message})> removeItem({
    required int cartItemId,
    Map<int, Product>? existingProductsById,
    Map<int, bool>? selectionByProductId,
  }) async {
    final token = await _requireToken();
    return _service.removeItem(
      token: token,
      cartItemId: cartItemId,
      existingProductsById: existingProductsById,
      selectionByProductId: selectionByProductId,
    );
  }

  Future<({CartData cart, String message})> clearCart() async {
    final token = await _requireToken();
    return _service.clearCart(token);
  }
}

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_mola/core/api_client.dart';
import 'package:project_mola/models/product.dart';
import 'package:project_mola/repositories/cart_repository.dart';
import 'package:project_mola/repositories/profile_repository.dart'
    show TokenStorage;
import 'package:project_mola/services/cart_service.dart';
import 'package:project_mola/view_models/cart_view_model.dart';

class _FakeTokenStorage implements TokenStorage {
  _FakeTokenStorage([this.token]);

  String? token;

  @override
  Future<void> clearToken() async => token = null;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String token) async => this.token = token;
}

Map<String, dynamic> _cartJson({
  required List<Map<String, dynamic>> items,
  String message = 'Keranjang berhasil diambil.',
  int totalItems = 0,
  num totalPrice = 0,
}) {
  return <String, dynamic>{
    'success': true,
    'message': message,
    'data': <String, dynamic>{
      'id': 7,
      'status': 'active',
      'total_items': totalItems,
      'total_price': totalPrice,
      'items': items,
    },
  };
}

Map<String, dynamic> _itemJson({
  int cartItemId = 11,
  int productId = 1,
  int quantity = 2,
  String price = '5499000.00',
}) {
  return <String, dynamic>{
    'id': cartItemId,
    'product': <String, dynamic>{
      'id': productId,
      'name': 'Samsung Galaxy A55',
      'sku': 'HP-SAM-A55-001',
      'image_url': null,
      'is_active': true,
    },
    'quantity': quantity,
    'price': price,
    'subtotal': 5499000 * quantity,
  };
}

void main() {
  test('CartService calls all 5 Cart REST endpoints with expected headers and payloads', () async {
    final calls = <({String method, String path, String? body, Map<String, String> headers})>[];

    final mockClient = MockClient((request) async {
      calls.add((
        method: request.method,
        path: request.url.path,
        body: request.body.isEmpty ? null : request.body,
        headers: request.headers,
      ));

      if (request.method == 'GET' && request.url.path.endsWith('/cart')) {
        return http.Response(
          jsonEncode(_cartJson(
            items: [_itemJson(cartItemId: 11, quantity: 2)],
            totalItems: 2,
            totalPrice: 10998000,
          )),
          200,
        );
      }
      if (request.method == 'POST' && request.url.path.endsWith('/cart/items')) {
        return http.Response(
          jsonEncode(_cartJson(
            message: 'Produk berhasil ditambahkan ke keranjang.',
            items: [_itemJson(cartItemId: 11, quantity: 2)],
            totalItems: 2,
            totalPrice: 10998000,
          )),
          200,
        );
      }
      if (request.method == 'PUT' && request.url.path.endsWith('/cart/items/11')) {
        return http.Response(
          jsonEncode(_cartJson(
            message: 'Jumlah produk berhasil diperbarui.',
            items: [_itemJson(cartItemId: 11, quantity: 3)],
            totalItems: 3,
            totalPrice: 16497000,
          )),
          200,
        );
      }
      if (request.method == 'DELETE' && request.url.path.endsWith('/cart/items/11')) {
        return http.Response(
          jsonEncode(_cartJson(
            message: 'Produk berhasil dihapus dari keranjang.',
            items: const [],
            totalItems: 0,
            totalPrice: 0,
          )),
          200,
        );
      }
      if (request.method == 'DELETE' && request.url.path.endsWith('/cart')) {
        return http.Response(
          jsonEncode(_cartJson(
            message: 'Keranjang berhasil dikosongkan.',
            items: const [],
            totalItems: 0,
            totalPrice: 0,
          )),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final service = CartService(apiClient: ApiClient(httpClient: mockClient));

    final fetched = await service.getCart('tok-1');
    expect(fetched.id, 7);
    expect(fetched.items, hasLength(1));
    expect(fetched.items.first.cartItemId, 11);
    expect(fetched.items.first.quantity, 2);
    expect(fetched.items.first.product.price, 5499000);

    final added = await service.addItem(token: 'tok-1', productId: 1, quantity: 2);
    expect(added.cart.totalItems, 2);
    expect(jsonDecode(calls[1].body!), {'product_id': 1, 'quantity': 2});

    final updated = await service.updateItemQuantity(
      token: 'tok-1',
      cartItemId: 11,
      quantity: 3,
    );
    expect(updated.cart.items.first.quantity, 3);
    expect(jsonDecode(calls[2].body!), {'quantity': 3});

    final removed = await service.removeItem(token: 'tok-1', cartItemId: 11);
    expect(removed.cart.items, isEmpty);

    final cleared = await service.clearCart('tok-1');
    expect(cleared.cart.items, isEmpty);

    for (final call in calls) {
      expect(call.headers['api-key'], ApiClient.apiKey);
      expect(call.headers['authorization'], 'Bearer tok-1');
    }
  });

  test('CartViewModel syncs with CartRepository and rolls back on API error', () async {
    var shouldFailNext = false;
    var serverQty = 1;

    final mockClient = MockClient((request) async {
      if (shouldFailNext) {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Stok tidak mencukupi.'}),
          422,
        );
      }
      if (request.method == 'GET' && request.url.path.endsWith('/cart')) {
        return http.Response(
          jsonEncode(_cartJson(
            items: [_itemJson(cartItemId: 11, quantity: serverQty)],
            totalItems: serverQty,
            totalPrice: 5499000 * serverQty,
          )),
          200,
        );
      }
      if (request.method == 'POST' && request.url.path.endsWith('/cart/items')) {
        serverQty = 2;
        return http.Response(
          jsonEncode(_cartJson(
            items: [_itemJson(cartItemId: 11, quantity: serverQty)],
            totalItems: serverQty,
            totalPrice: 5499000 * serverQty,
          )),
          200,
        );
      }
      if (request.method == 'PUT' && request.url.path.endsWith('/cart/items/11')) {
        final decoded = jsonDecode(request.body) as Map<String, dynamic>;
        serverQty = decoded['quantity'] as int;
        return http.Response(
          jsonEncode(_cartJson(
            items: [_itemJson(cartItemId: 11, quantity: serverQty)],
            totalItems: serverQty,
            totalPrice: 5499000 * serverQty,
          )),
          200,
        );
      }
      if (request.method == 'DELETE' && request.url.path.endsWith('/cart')) {
        return http.Response(
          jsonEncode(_cartJson(items: const [], totalItems: 0, totalPrice: 0)),
          200,
        );
      }
      return http.Response('Not found', 404);
    });

    final storage = _FakeTokenStorage('tok-1');
    final repo = CartRepository(
      service: CartService(apiClient: ApiClient(httpClient: mockClient)),
      tokenStorage: storage,
    );
    final vm = CartViewModel(repository: repo);

    await vm.loadCart();
    expect(vm.items, hasLength(1));
    expect(vm.items.first.cartItemId, 11);
    expect(vm.items.first.quantity, 1);

    const product = Product(
      id: 1,
      name: 'Samsung Galaxy A55',
      slug: 'samsung-galaxy-a55',
      price: 5499000,
      stock: 10,
      isActive: true,
    );

    vm.addProduct(product, quantity: 1);
    await Future<void>.delayed(Duration.zero);
    expect(vm.items.first.quantity, 2);
    expect(vm.errorMessage, isNull);

    // Trigger error on increment and verify rollback.
    shouldFailNext = true;
    final ok = vm.incrementQuantity(1);
    expect(ok, isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(vm.items.first.quantity, 2);
    expect(vm.errorMessage, 'Stok tidak mencukupi.');

    shouldFailNext = false;
    final cleared = await vm.clearCart();
    expect(cleared, isTrue);
    expect(vm.items, isEmpty);
  });
}

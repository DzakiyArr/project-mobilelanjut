import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project_mola/core/api_client.dart';
import 'package:project_mola/main.dart';
import 'package:project_mola/models/product.dart';
import 'package:project_mola/repositories/auth_repository.dart';
import 'package:project_mola/repositories/product_repository.dart';
import 'package:project_mola/repositories/profile_repository.dart';
import 'package:project_mola/services/auth_service.dart';
import 'package:project_mola/services/product_service.dart';
import 'package:project_mola/services/profile_service.dart';
import 'package:project_mola/view_models/auth_view_model.dart';
import 'package:project_mola/view_models/product_view_model.dart';
import 'package:project_mola/view_models/profile_view_model.dart';
import 'package:project_mola/views/manage_products_view.dart';
import 'package:project_mola/views/product_form_view.dart';
import 'package:project_mola/views/profile_view.dart';

final Uint8List _samplePngBytes = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage([this._token]);
  String? _token;

  @override
  Future<void> clearToken() async => _token = null;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async => _token = token;
}

Map<String, dynamic> _productMap({
  required int id,
  required String name,
  String sku = 'HW-01',
  String price = '250000.00',
  int stock = 8,
  String? weight = '0.213',
  bool isActive = true,
}) => <String, dynamic>{
  'id': id,
  'category': <String, dynamic>{
    'id': 1,
    'name': 'Elektronik',
    'slug': 'elektronik',
  },
  'name': name,
  'slug': name.toLowerCase().replaceAll(' ', '-'),
  'sku': sku,
  'description': 'Deskripsi $name',
  'price': price,
  'stock': stock,
  'weight': weight,
  'image': null,
  'image_url': null,
  'is_active': isActive,
};

Map<String, dynamic> _productsResponse() => <String, dynamic>{
  'success': true,
  'message': 'OK',
  'data': <Map<String, dynamic>>[_productMap(id: 1, name: 'Headset Wireless')],
  'pagination': <String, dynamic>{
    'current_page': 1,
    'per_page': 10,
    'total': 1,
    'last_page': 1,
  },
};

Map<String, dynamic> _profileResponse({required String role}) =>
    <String, dynamic>{
      'success': true,
      'message': 'OK',
      'data': <String, dynamic>{
        'user': <String, dynamic>{
          'id': role == 'admin' ? 1 : 14,
          'name': role == 'admin' ? 'Admin Mola' : 'Budi Santoso',
          'email': role == 'admin' ? 'admin@mola.id' : 'budi@example.com',
          'phone': '081234567890',
          'role': role,
        },
        'profile': <String, dynamic>{
          'full_name': role == 'admin' ? 'Admin Mola' : 'Budi Santoso',
        },
      },
    };

MockClient _mockServer({required String role}) {
  var createdId = 5;
  var currentProduct = _productMap(
    id: 5,
    name: 'Keyboard Mekanikal',
    sku: 'KB-001',
    price: '450000.00',
    stock: 15,
  );

  return MockClient.streaming((req, bodyStream) async {
    final rawBytes = await bodyStream.toBytes();
    final bodyText = utf8.decode(rawBytes, allowMalformed: true);
    final path = req.url.path;

    http.StreamedResponse jsonResp(
      Map<String, dynamic> payload, [
      int code = 200,
    ]) {
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(payload))),
        code,
      );
    }

    if (req.method == 'GET' && path.endsWith('/categories')) {
      return jsonResp(<String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'name': 'Elektronik',
            'slug': 'elektronik',
            'is_active': true,
          },
        ],
        'pagination': <String, dynamic>{
          'current_page': 1,
          'per_page': 10,
          'total': 1,
          'last_page': 1,
        },
      });
    }
    if (req.method == 'GET' && path.endsWith('/products')) {
      return jsonResp(_productsResponse());
    }
    if (req.method == 'POST' && path.endsWith('/products')) {
      final hasNewName = bodyText.contains('Keyboard Mekanikal');
      currentProduct = _productMap(
        id: createdId,
        name: hasNewName ? 'Keyboard Mekanikal' : 'Samsung Galaxy A55',
        sku: hasNewName ? 'KB-001' : 'HP-SAM-A55-001',
        price: hasNewName ? '450000.00' : '5499000.00',
        stock: hasNewName ? 15 : 25,
      );
      return jsonResp(<String, dynamic>{
        'success': true,
        'message': 'Produk berhasil ditambahkan.',
        'data': currentProduct,
      }, 201);
    }
    if (req.method == 'PUT' && path.contains('/products/')) {
      if (bodyText.contains('Keyboard Mekanikal Pro')) {
        currentProduct = <String, dynamic>{
          ...currentProduct,
          'name': 'Keyboard Mekanikal Pro',
        };
      }
      if (bodyText.contains('name="is_active"\r\n\r\n0')) {
        currentProduct = <String, dynamic>{
          ...currentProduct,
          'is_active': false,
        };
      } else if (bodyText.contains('name="is_active"\r\n\r\n1')) {
        currentProduct = <String, dynamic>{
          ...currentProduct,
          'is_active': true,
        };
      }
      return jsonResp(<String, dynamic>{
        'success': true,
        'message': 'Produk berhasil diperbarui.',
        'data': currentProduct,
      });
    }
    if (req.method == 'DELETE' && path.contains('/products/')) {
      return jsonResp(<String, dynamic>{
        'success': true,
        'message': 'Produk berhasil dihapus.',
      });
    }
    if (req.method == 'GET' && path.endsWith('/profile')) {
      return jsonResp(_profileResponse(role: role));
    }
    if (req.method == 'POST' && path.endsWith('/login')) {
      return jsonResp(<String, dynamic>{
        'success': true,
        'message': 'Login berhasil.',
        'data': <String, dynamic>{
          'user': <String, dynamic>{
            'id': role == 'admin' ? 1 : 14,
            'name': role == 'admin' ? 'Admin Mola' : 'Budi Santoso',
            'email': role == 'admin' ? 'admin@mola.id' : 'budi@example.com',
            'role': role,
          },
          'token': 'token-$role',
        },
      });
    }
    return jsonResp(<String, dynamic>{}, 404);
  });
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('ProductService sends POST, PUT multipart and DELETE /products with headers', () async {
    final captured =
        <
          ({
            String method,
            String path,
            Map<String, String> headers,
            String body,
          })
        >[];

    final service = ProductService(
      apiClient: ApiClient(
        httpClient: MockClient.streaming((req, bodyStream) async {
          final bytes = await bodyStream.toBytes();
          final body = utf8.decode(bytes, allowMalformed: true);
          captured.add((
            method: req.method,
            path: req.url.path,
            headers: req.headers,
            body: body,
          ));

          if (req.method == 'DELETE') {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode(<String, dynamic>{
                    'success': true,
                    'message': 'Produk berhasil dihapus.',
                  }),
                ),
              ),
              200,
            );
          }

          return http.StreamedResponse(
            Stream.value(
              utf8.encode(
                jsonEncode(<String, dynamic>{
                  'success': true,
                  'message': req.method == 'POST'
                      ? 'Produk berhasil ditambahkan.'
                      : 'Produk berhasil diperbarui.',
                  'data': _productMap(
                    id: 5,
                    name: req.method == 'POST'
                        ? 'Samsung Galaxy A55'
                        : 'Samsung Galaxy A55 5G',
                    sku: 'HP-SAM-A55-001',
                    price: req.method == 'POST' ? '5499000.00' : '5299000.00',
                    stock: req.method == 'POST' ? 25 : 30,
                  ),
                }),
              ),
            ),
            req.method == 'POST' ? 201 : 200,
          );
        }),
      ),
    );

    final created = await service.createProduct(
      token: 'admin-tok',
      request: ProductRequest(
        categoryId: 1,
        name: 'Samsung Galaxy A55',
        sku: 'HP-SAM-A55-001',
        description: 'Smartphone Samsung Galaxy A55',
        price: 5499000,
        stock: 25,
        weight: 0.213,
        isActive: true,
        imageBytes: _samplePngBytes,
        imageFilename: 'product.png',
      ),
    );
    expect(created.product.id, 5);
    expect(created.message, 'Produk berhasil ditambahkan.');
    expect(captured[0].method, 'POST');
    expect(captured[0].path.endsWith('/products'), isTrue);
    expect(captured[0].headers['api-key'], 'moL@-2026');
    expect(captured[0].headers['authorization'], 'Bearer admin-tok');
    expect(
      captured[0].headers['content-type'],
      contains('multipart/form-data'),
    );
    expect(captured[0].body, contains('Samsung Galaxy A55'));
    expect(captured[0].body, contains('HP-SAM-A55-001'));
    expect(captured[0].body, contains('0.213'));
    expect(captured[0].body, contains('filename="product.png"'));

    final updated = await service.updateProduct(
      token: 'admin-tok',
      id: 5,
      request: const ProductRequest(
        name: 'Samsung Galaxy A55 5G',
        price: 5299000,
        stock: 30,
      ),
    );
    expect(updated.product.name, 'Samsung Galaxy A55 5G');
    expect(captured[1].method, 'PUT');
    expect(captured[1].path.endsWith('/products/5'), isTrue);
    expect(
      captured[1].headers['content-type'],
      contains('multipart/form-data'),
    );
    expect(captured[1].body, contains('Samsung Galaxy A55 5G'));

    final deleteMsg = await service.deleteProduct(token: 'admin-tok', id: 5);
    expect(deleteMsg, 'Produk berhasil dihapus.');
    expect(captured[2].method, 'DELETE');
    expect(captured[2].path.endsWith('/products/5'), isTrue);
    expect(captured[2].headers['authorization'], 'Bearer admin-tok');
  });

  testWidgets('Guest cannot access /admin/products route', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: _mockServer(role: 'customer')),
        tokenStorage: _MemoryTokenStorage(),
        initialRoute: '/admin/products',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ManageProductsView), findsOneWidget);
    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(find.text('Tambah'), findsNothing);
  });

  testWidgets(
    'Customer cannot see Produk tab or Panel Admin and is blocked on /admin/products',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MolaStoreApp(
          apiClient: ApiClient(httpClient: _mockServer(role: 'customer')),
          tokenStorage: _MemoryTokenStorage('token-customer'),
          initialRoute: '/home',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Produk'), findsNothing);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileView), findsOneWidget);
      expect(find.text('Kelola Produk'), findsNothing);

      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      nav.pushNamed('/admin/products');
      await tester.pumpAndSettle();

      expect(find.text('Akses Ditolak'), findsOneWidget);
      expect(find.text('Tambah'), findsNothing);
    },
  );

  testWidgets('Admin login opens Kelola Produk immediately', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: _mockServer(role: 'admin')),
        tokenStorage: _MemoryTokenStorage(),
        initialRoute: '/login',
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'admin@mola.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    expect(find.byType(ManageProductsView), findsOneWidget);
    expect(find.text('Headset Wireless'), findsOneWidget);
    expect(find.text('Akses Ditolak'), findsNothing);
  });

  testWidgets('Admin login from Profile opens the Produk tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: _mockServer(role: 'admin')),
        tokenStorage: _MemoryTokenStorage(),
        initialRoute: '/home',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'admin@mola.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(ManageProductsView), findsOneWidget);
    expect(find.text('Headset Wireless'), findsOneWidget);
    expect(find.text('Akses Ditolak'), findsNothing);
  });

  testWidgets(
    'Admin can access Kelola Produk and perform POST, PUT, and DELETE via API',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MolaStoreApp(
          apiClient: ApiClient(httpClient: _mockServer(role: 'admin')),
          tokenStorage: _MemoryTokenStorage('token-admin'),
          initialRoute: '/home',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Produk'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('PANEL ADMIN'), findsNothing);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Kelola Produk'), findsOneWidget);

    await tester.tap(find.text('Produk'));
    await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Kelola Produk'));
      await tester.tap(find.text('Kelola Produk'));
      await tester.pumpAndSettle();

      expect(find.byType(ManageProductsView), findsOneWidget);
      expect(find.text('Headset Wireless'), findsOneWidget);
      expect(find.text('Rp 250.000'), findsOneWidget);

      // Tambah produk baru -> POST /products
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductFormView), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: Samsung Galaxy A55'),
        'Keyboard Mekanikal',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: HP-SAM-A55-001'),
        'KB-001',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '5499000'),
        '450000',
      );
      await tester.enterText(find.widgetWithText(TextFormField, '25'), '15');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Produk'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Produk'));
      await tester.pumpAndSettle();

      expect(find.text('Produk berhasil ditambahkan.'), findsOneWidget);
      expect(find.text('Keyboard Mekanikal'), findsOneWidget);
      expect(find.text('Rp 450.000'), findsOneWidget);

      // Edit produk -> PUT /products/5
      await tester.tap(find.byTooltip('Edit produk').first);
      await tester.pumpAndSettle();
      expect(find.byType(ProductFormView), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Keyboard Mekanikal'),
        'Keyboard Mekanikal Pro',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Perubahan'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Produk berhasil diperbarui.'), findsOneWidget);
      expect(find.text('Keyboard Mekanikal Pro'), findsOneWidget);

      // Toggle status Aktif -> Nonaktif (PUT /products/5)
      await tester.tap(find.text('Aktif').first);
      await tester.pumpAndSettle();
      expect(find.text('Nonaktif'), findsOneWidget);

      // Hapus produk -> DELETE /products/5
      await tester.tap(find.byTooltip('Hapus produk').first);
      await tester.pumpAndSettle();
      expect(find.text('Hapus Produk?'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Produk berhasil dihapus.'), findsOneWidget);
      expect(find.text('Keyboard Mekanikal Pro'), findsNothing);
      expect(find.text('Headset Wireless'), findsOneWidget);
    },
  );

  testWidgets(
    'ProductFormView uses image preview & picker and surfaces 422 field errors',
    (WidgetTester tester) async {
      final client = ApiClient(
        httpClient: MockClient.streaming((req, bodyStream) async {
          await bodyStream.drain<void>();
          if (req.method == 'POST' && req.url.path.endsWith('/products')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode(<String, dynamic>{
                    'success': false,
                    'message': 'Validasi produk gagal.',
                    'errors': <String, dynamic>{
                      'sku': <String>['SKU sudah digunakan.'],
                    },
                  }),
                ),
              ),
              422,
            );
          }
          if (req.method == 'GET' && req.url.path.endsWith('/profile')) {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(jsonEncode(_profileResponse(role: 'admin'))),
              ),
              200,
            );
          }
          return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode(_productsResponse()))),
            200,
          );
        }),
      );
      final storage = _MemoryTokenStorage('token-admin');
      final profileVm = ProfileViewModel(
        repository: ProfileRepository(
          service: ProfileService(client),
          tokenStorage: storage,
        ),
      );
      final authVm = AuthViewModel(
        repository: AuthRepository(
          service: AuthService(apiClient: client),
          tokenStorage: storage,
        ),
      );
      final productVm = ProductViewModel(
        repository: ProductRepository(
          service: ProductService(apiClient: client),
          tokenStorage: storage,
        ),
      );

      await profileVm.loadProfile();

      await tester.pumpWidget(
        MaterialApp(
          home: ManageProductsView(
            productViewModel: productVm,
            profileViewModel: profileVm,
            authViewModel: authVm,
            isAuthenticated: true,
            onPickImage: () async =>
                (bytes: _samplePngBytes, filename: 'keyboard.png'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();

      expect(find.text('URL Gambar Produk (Opsional)'), findsNothing);
      expect(find.text('Belum ada foto produk'), findsOneWidget);

      await tester.ensureVisible(find.text('Pilih Gambar'));
      await tester.tap(find.text('Pilih Gambar'));
      await tester.pumpAndSettle();

      expect(find.text('keyboard.png'), findsOneWidget);
      expect(find.text('Ubah Gambar'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: Samsung Galaxy A55'),
        'Keyboard Mekanikal',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contoh: HP-SAM-A55-001'),
        'KB-DUPLICATE',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '5499000'),
        '450000',
      );
      await tester.enterText(find.widgetWithText(TextFormField, '25'), '15');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Produk'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Produk'));
      await tester.pumpAndSettle();

      expect(find.text('Validasi produk gagal.'), findsOneWidget);
      expect(find.text('SKU sudah digunakan.'), findsOneWidget);
    },
  );
}

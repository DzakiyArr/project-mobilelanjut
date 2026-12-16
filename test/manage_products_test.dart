import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_mola/core/api_client.dart';
import 'package:project_mola/main.dart';
import 'package:project_mola/repositories/profile_repository.dart';
import 'package:project_mola/view_models/auth_view_model.dart';
import 'package:project_mola/view_models/product_view_model.dart';
import 'package:project_mola/view_models/profile_view_model.dart';
import 'package:project_mola/repositories/auth_repository.dart';
import 'package:project_mola/repositories/product_repository.dart';
import 'package:project_mola/services/auth_service.dart';
import 'package:project_mola/services/product_service.dart';
import 'package:project_mola/services/profile_service.dart';
import 'package:project_mola/views/manage_categories_view.dart';
import 'package:project_mola/views/manage_products_view.dart';
import 'package:project_mola/views/product_form_view.dart';
import 'package:project_mola/views/profile_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

final Uint8List _samplePngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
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

Map<String, dynamic> _productsResponse() => <String, dynamic>{
      'success': true,
      'message': 'OK',
      'data': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'category': <String, dynamic>{
            'id': 1,
            'name': 'Elektronik',
            'slug': 'elektronik',
          },
          'name': 'Headset Wireless',
          'slug': 'headset-wireless',
          'sku': 'HW-01',
          'description': 'Suara jernih',
          'price': '250000.00',
          'stock': 8,
          'weight': '200.00',
          'image': null,
          'image_url': null,
          'is_active': true,
        },
      ],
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
          'email':
              role == 'admin' ? 'admin@mola.id' : 'budi@example.com',
          'phone': '081234567890',
          'role': role,
        },
        'profile': <String, dynamic>{
          'full_name': role == 'admin' ? 'Admin Mola' : 'Budi Santoso',
        },
      },
    };

MockClient _mockServer({required String role}) {
  return MockClient((req) async {
    if (req.method == 'GET' && req.url.path.endsWith('/products')) {
      return http.Response(jsonEncode(_productsResponse()), 200);
    }
    if (req.method == 'POST' && req.url.path.endsWith('/login')) {
      return http.Response(
        jsonEncode(<String, dynamic>{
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
        }),
        200,
      );
    }
    if (req.method == 'GET' && req.url.path.endsWith('/profile')) {
      return http.Response(jsonEncode(_profileResponse(role: role)), 200);
    }
    if (req.method == 'GET' && req.url.path.endsWith('/categories')) {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'success': true,
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 1,
              'name': 'Elektronik',
              'slug': 'elektronik',
              'is_active': true,
            },
            <String, dynamic>{
              'id': 2,
              'name': 'Fashion',
              'slug': 'fashion',
              'is_active': true,
            },
          ],
          'pagination': <String, dynamic>{
            'current_page': 1,
            'last_page': 1,
          },
        }),
        200,
      );
    }
    return http.Response('{}', 404);
  });
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('Guest cannot access /admin/products route',
      (WidgetTester tester) async {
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
      'Customer cannot see Kelola tab or Panel Admin and is blocked on /admin/products',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: _mockServer(role: 'customer')),
        tokenStorage: _MemoryTokenStorage('token-customer'),
        initialRoute: '/home',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kelola'), findsNothing);
    expect(find.text('Kategori'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileView), findsOneWidget);
    expect(find.text('Kelola Produk'), findsNothing);

    // Direct navigation attempt to /admin/products is blocked
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pushNamed('/admin/products');
    await tester.pumpAndSettle();

    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(find.text('Tambah'), findsNothing);
  });

  testWidgets(
      'Admin can access Kelola Produk and add, edit, toggle, and delete products',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: _mockServer(role: 'admin')),
        tokenStorage: _MemoryTokenStorage('token-admin'),
        initialRoute: '/home',
      ),
    );
    await tester.pumpAndSettle();

    // Admin tab Kelola & Kategori terlihat terpisah di bottom navigation
    expect(find.text('Kelola'), findsOneWidget);
    expect(find.text('Kategori'), findsOneWidget);
    final destinations = tester
        .widget<NavigationBar>(find.byType(NavigationBar))
        .destinations
        .cast<NavigationDestination>()
        .map((destination) => destination.label)
        .toList();
    expect(destinations, ['Home', 'Kelola', 'Kategori', 'Profile']);

    // Masuk lewat Panel Admin di ProfileView
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Kelola Produk'), findsOneWidget);
    expect(find.text('Kelola Kategori'), findsAtLeastNWidgets(1));

    await tester.ensureVisible(find.text('Kelola Produk'));
    await tester.tap(find.text('Kelola Produk'));
    await tester.pumpAndSettle();

    expect(find.byType(ManageProductsView), findsOneWidget);
    // Tombol Kategori hanya ada di bottom navigation, tidak di dalam header Kelola Produk
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Headset Wireless'), findsOneWidget);
    expect(find.text('Rp 250.000'), findsOneWidget);

    // Tambah produk baru
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductFormView), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Contoh: Headset Wireless Pro',
      ),
      'Keyboard Mekanikal',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '150000'),
      '450000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '10'),
      '15',
    );
    await tester.ensureVisible(find.text('Simpan Produk'));
    await tester.tap(find.text('Simpan Produk'));
    await tester.pumpAndSettle();

    expect(find.text('Keyboard Mekanikal'), findsOneWidget);
    expect(find.text('Rp 450.000'), findsOneWidget);

    // Edit produk baru
    await tester.tap(find.byTooltip('Edit produk').first);
    await tester.pumpAndSettle();
    expect(find.byType(ProductFormView), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Keyboard Mekanikal'),
      'Keyboard Mekanikal Pro',
    );
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Keyboard Mekanikal Pro'), findsOneWidget);

    // Toggle status Aktif -> Nonaktif
    await tester.tap(find.text('Aktif').first);
    await tester.pumpAndSettle();
    expect(find.text('Nonaktif'), findsOneWidget);

    // Hapus produk
    await tester.tap(find.byTooltip('Hapus produk').first);
    await tester.pumpAndSettle();
    expect(find.text('Hapus Produk?'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Keyboard Mekanikal Pro'), findsNothing);
    expect(find.text('Headset Wireless'), findsOneWidget);

    // Tab Kategori membuka halaman Kelola Kategori secara terpisah
    await tester.tap(find.text('Kategori'));
    await tester.pumpAndSettle();
    expect(find.byType(ManageCategoriesView), findsOneWidget);
    expect(find.text('Elektronik'), findsOneWidget);

    final categorySearch = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'Cari kategori...',
    );
    await tester.enterText(categorySearch, 'fashion');
    await tester.pumpAndSettle();
    expect(find.text('Fashion'), findsOneWidget);
    expect(find.text('Elektronik'), findsNothing);

    await tester.enterText(categorySearch, '');
    await tester.pumpAndSettle();
    expect(find.text('Elektronik'), findsOneWidget);
    expect(find.text('Fashion'), findsOneWidget);
  });

  testWidgets(
      'ProductFormView uses image preview & picker instead of public URL input',
      (WidgetTester tester) async {
    final client = ApiClient(httpClient: _mockServer(role: 'admin'));
    final storage = _MemoryTokenStorage('token-admin');
    final profileVm = ProfileViewModel(
      repository: ProfileRepository(
        service: ProfileService(apiClient: client),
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
          onPickImage: () async => (
            bytes: _samplePngBytes,
            filename: 'keyboard.png',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    // Tidak ada field URL gambar publik
    expect(find.text('URL Gambar Produk (Opsional)'), findsNothing);
    expect(find.text('Belum ada foto produk'), findsOneWidget);
    expect(find.text('Pilih Gambar'), findsOneWidget);

    await tester.ensureVisible(find.text('Pilih Gambar'));
    await tester.tap(find.text('Pilih Gambar'));
    await tester.pumpAndSettle();

    expect(find.text('keyboard.png'), findsOneWidget);
    expect(find.text('Ubah Gambar'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    // Hapus gambar kembali ke placeholder
    await tester.ensureVisible(find.text('Hapus'));
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada foto produk'), findsOneWidget);
    expect(find.text('Pilih Gambar'), findsOneWidget);
  });

  testWidgets('ProductFormView loads all paginated categories from GET /categories',
      (WidgetTester tester) async {
    final mockClient = MockClient((req) async {
      if (req.method == 'GET' && req.url.path.endsWith('/categories')) {
        final page = req.url.queryParameters['page'] ?? '1';
        if (page == '1') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 10,
                  'name': 'Diecast',
                  'slug': 'diecast',
                  'is_active': true,
                },
                <String, dynamic>{
                  'id': 11,
                  'name': 'Photocard',
                  'slug': 'photocard',
                  'is_active': true,
                },
              ],
              'pagination': <String, dynamic>{
                'current_page': 1,
                'last_page': 2,
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 12,
                'name': 'Cakes',
                'slug': 'cakes',
                'is_active': true,
              },
            ],
            'pagination': <String, dynamic>{
              'current_page': 2,
              'last_page': 2,
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final productVm = ProductViewModel(
      repository: ProductRepository(
        service: ProductService(apiClient: ApiClient(httpClient: mockClient)),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ProductFormView(productViewModel: productVm),
      ),
    );
    await tester.pumpAndSettle();

    // Dropdown now shows API categories from page 1 & page 2 instead of static defaults
    expect(find.text('Diecast'), findsOneWidget);
    await tester.tap(find.text('Diecast'));
    await tester.pumpAndSettle();

    expect(find.text('Photocard'), findsOneWidget);
    expect(find.text('Cakes'), findsOneWidget);
  });
}

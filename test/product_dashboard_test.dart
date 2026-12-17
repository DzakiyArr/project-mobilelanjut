import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_mola/core/api_client.dart';
import 'package:project_mola/main.dart';
import 'package:project_mola/models/product.dart';
import 'package:project_mola/repositories/profile_repository.dart';
import 'package:project_mola/services/product_service.dart';
import 'package:project_mola/views/home_dashboard_view.dart';
import 'package:project_mola/views/login_view.dart';
import 'package:project_mola/views/register_view.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<void> clearToken() async => _token = null;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async => _token = token;
}

Map<String, dynamic> _productJson({
  required int id,
  required String name,
  String price = '200000.00',
  int stock = 12,
  int categoryId = 1,
  String categoryName = 'Elektronik',
}) => <String, dynamic>{
  'id': id,
  'category': <String, dynamic>{
    'id': categoryId,
    'name': categoryName,
    'slug': categoryName.toLowerCase().replaceAll(' ', '-'),
  },
  'name': name,
  'slug': name.toLowerCase().replaceAll(' ', '-'),
  'sku': 'SKU-$id',
  'description': 'Deskripsi $name',
  'price': price,
  'stock': stock,
  'weight': '200.00',
  'image': null,
  'image_url': null,
  'is_active': true,
};

Map<String, dynamic> _productsPageResponse({
  required int page,
  required int total,
  required int lastPage,
  required List<Map<String, dynamic>> items,
}) => <String, dynamic>{
  'success': true,
  'message': 'Daftar produk berhasil diambil.',
  'data': items,
  'pagination': <String, dynamic>{
    'current_page': page,
    'per_page': 10,
    'total': total,
    'last_page': lastPage,
  },
};

Map<String, dynamic> _profileResponse() => <String, dynamic>{
  'success': true,
  'message': 'Profil berhasil diambil.',
  'data': <String, dynamic>{
    'user': <String, dynamic>{
      'id': 14,
      'name': 'Budi Santoso',
      'email': 'budi@example.com',
      'phone': '081234567890',
      'role': 'customer',
    },
    'profile': <String, dynamic>{
      'full_name': 'Budi Santoso',
      'gender': 'male',
      'birth_date': '1998-05-20',
      'avatar': null,
      'address': 'Jl. Sudirman No. 10',
      'city': 'Bandar Lampung',
      'province': 'Lampung',
      'postal_code': '35111',
    },
  },
};

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('ProductService.fetchProducts sends search and category filters', () async {
    late http.Request captured;
    final service = ProductService(
      apiClient: ApiClient(
        httpClient: MockClient((req) async {
          captured = req;
          return http.Response(
            jsonEncode(
              _productsPageResponse(
                page: 1,
                total: 1,
                lastPage: 1,
                items: <Map<String, dynamic>>[
                  _productJson(id: 3, name: 'Smartphone Samsung Galaxy A15'),
                ],
              ),
            ),
            200,
          );
        }),
      ),
    );

    final result = await service.fetchProducts(
      page: 1,
      search: 'Samsung',
      categoryId: 2,
    );

    expect(captured.method, 'GET');
    expect(captured.url.path.endsWith('/products'), isTrue);
    expect(captured.headers['accept'], 'application/json');
    expect(captured.headers['api-key'], 'moL@-2026');
    expect(
      captured.url.queryParameters,
      <String, String>{
        'page': '1',
        'search': 'Samsung',
        'category_id': '2',
      },
    );
    expect(result.products.length, 1);
    expect(result.products.first.name, 'Smartphone Samsung Galaxy A15');
    expect(result.products.first.formattedPrice, 'Rp 200.000');
    expect(result.pagination.total, 1);
  });

  testWidgets('Splash navigates directly to HomeDashboardView (All Produk)', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((req) async {
      if (req.method == 'GET' && req.url.path.endsWith('/products')) {
        return http.Response(
          jsonEncode(
            _productsPageResponse(
              page: 1,
              total: 2,
              lastPage: 1,
              items: <Map<String, dynamic>>[
                _productJson(id: 1, name: 'Laptop Asus Vivobook 14'),
                _productJson(
                  id: 2,
                  name: 'Blouse',
                  categoryId: 2,
                  categoryName: 'Fashion',
                ),
              ],
            ),
          ),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: mockClient),
        tokenStorage: _MemoryTokenStorage(),
        initialRoute: '/splash',
        splashDuration: const Duration(milliseconds: 50),
      ),
    );

    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(find.byType(HomeDashboardView), findsOneWidget);
    expect(find.text('Mola Mart'), findsOneWidget);
    expect(find.text('All Produk'), findsOneWidget);
    expect(find.text('Laptop Asus Vivobook 14'), findsOneWidget);
  });

  testWidgets(
    'Dashboard searches products, paginates results, and triggers onProductTap',
    (WidgetTester tester) async {
      final capturedQueries = <Map<String, String>>[];
      Product? tappedProduct;

      final page1Items = List<Map<String, dynamic>>.generate(
        10,
        (i) => _productJson(
          id: i + 1,
          name: 'Produk Halaman 1 - ${i + 1}',
          price: '${(i + 1) * 100000}.00',
          categoryId: i == 0 ? 2 : 1,
          categoryName: i == 0 ? 'Fashion' : 'Elektronik',
        ),
      );
      final page2Items = List<Map<String, dynamic>>.generate(
        4,
        (i) => _productJson(
          id: 11 + i,
          name: 'Produk Halaman 2 - ${i + 1}',
          price: '500000.00',
        ),
      );

      final mockClient = MockClient((req) async {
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
                <String, dynamic>{
                  'id': 3,
                  'name': 'Makanan dan Minuman',
                  'slug': 'makanan-dan-minuman',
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
        if (req.method == 'GET' && req.url.path.endsWith('/products')) {
          capturedQueries.add(req.url.queryParameters);
          final page =
              int.tryParse(req.url.queryParameters['page'] ?? '1') ?? 1;
          final search = req.url.queryParameters['search']?.toLowerCase();
          final categoryId = req.url.queryParameters['category_id'];
          final allItems = <Map<String, dynamic>>[...page1Items, ...page2Items];
          final filteredItems = allItems.where((item) {
            final itemCategoryId =
                (item['category'] as Map<String, dynamic>)['id'].toString();
            return (search == null ||
                    (item['name'] as String).toLowerCase().contains(search)) &&
                (categoryId == null || itemCategoryId == categoryId);
          }).toList();
          final resultItems = filteredItems.skip((page - 1) * 10).take(10);
          final lastPage = filteredItems.isEmpty
              ? 1
              : (filteredItems.length + 9) ~/ 10;

          return http.Response(
            jsonEncode(
              _productsPageResponse(
                page: page,
                total: filteredItems.length,
                lastPage: lastPage,
                items: resultItems.toList(),
              ),
            ),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      await tester.pumpWidget(
        MolaStoreApp(
          apiClient: ApiClient(httpClient: mockClient),
          tokenStorage: _MemoryTokenStorage(),
          initialRoute: '/home',
          onProductTap: (product) => tappedProduct = product,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cari produk...'), findsOneWidget);
      expect(find.text('Promo Mola Mart'), findsNothing);
      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Fashion'), findsAtLeastNWidgets(1));
      expect(find.byIcon(Icons.grid_view_rounded), findsNothing);
      final longCategoryLabel = find.text('Makanan dan Minuman');
      expect(tester.widget<Text>(longCategoryLabel).maxLines, 1);
      expect(find.byIcon(Icons.tune_rounded), findsNothing);

      await tester.tap(find.text('Fashion').first);
      await tester.pumpAndSettle();
      expect(capturedQueries.length, 2);
      expect(capturedQueries.last['category_id'], '2');
      expect(find.text('1 / 1 produk'), findsOneWidget);

      await tester.tap(find.text('Semua'));
      await tester.pumpAndSettle();
      expect(capturedQueries.length, 3);
      expect(capturedQueries.last['category_id'], isNull);

      expect(find.text('10 / 14 produk'), findsOneWidget);
      expect(find.text('Produk Halaman 1 - 1'), findsOneWidget);
      expect(find.text('Produk Halaman 2 - 1'), findsNothing);

      // Scroll down to bottom until page 2 loads and renders
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1800));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1800));
      await tester.pumpAndSettle();

      expect(capturedQueries.any((q) => q['page'] == '2'), isTrue);
      expect(find.text('Produk Halaman 2 - 1'), findsOneWidget);
      expect(
        find.text('Semua 14 produk sudah ditampilkan (Hal. 2/2)'),
        findsOneWidget,
      );

      // Tap product card -> triggers onProductTap
      await tester.tap(find.text('Produk Halaman 2 - 1'));
      await tester.pumpAndSettle();
      expect(tappedProduct?.id, 11);

      // Scroll back up and verify updated count badge
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 3600));
      await tester.pumpAndSettle();
      expect(find.text('14 / 14 produk'), findsOneWidget);

      final searchField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Cari produk...',
      );
      await tester.enterText(searchField, 'Produk Halaman 2 - 1');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Cari'));
      await tester.pumpAndSettle();

      expect(
        capturedQueries.any(
          (query) => query['search'] == 'Produk Halaman 2 - 1',
        ),
        isTrue,
      );
      expect(find.text('Produk Halaman 2 - 1'), findsNWidgets(2));
      expect(find.text('Produk Halaman 1 - 1'), findsNothing);
      expect(find.text('1 / 1 produk'), findsOneWidget);

      await tester.enterText(searchField, '');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Produk Halaman 1 - 1'), findsOneWidget);
      expect(find.text('10 / 14 produk'), findsOneWidget);
    },
  );

  testWidgets(
    'Optional auth flow: Guest Profile -> Register redirects to Login -> Login return to HomeDashboardView',
    (WidgetTester tester) async {
      final storage = _MemoryTokenStorage();

      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path.endsWith('/products')) {
          return http.Response(
            jsonEncode(
              _productsPageResponse(
                page: 1,
                total: 1,
                lastPage: 1,
                items: <Map<String, dynamic>>[
                  _productJson(id: 1, name: 'Laptop Asus Vivobook 14'),
                ],
              ),
            ),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/register')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'message': 'Registrasi berhasil.',
              'data': <String, dynamic>{
                'user': <String, dynamic>{
                  'id': 14,
                  'name': 'Budi Santoso',
                  'email': 'budi@example.com',
                  'role': 'customer',
                },
              },
            }),
            201,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/login')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'message': 'Login berhasil.',
              'data': <String, dynamic>{
                'user': <String, dynamic>{
                  'id': 14,
                  'name': 'Budi Santoso',
                  'email': 'budi@example.com',
                  'role': 'customer',
                },
                'token': '14|tokendemo',
              },
            }),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path.endsWith('/profile')) {
          return http.Response(jsonEncode(_profileResponse()), 200);
        }
        return http.Response('{}', 404);
      });

      await tester.pumpWidget(
        MolaStoreApp(
          apiClient: ApiClient(httpClient: mockClient),
          tokenStorage: storage,
          initialRoute: '/home',
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Profile tab as guest
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke Akun Mola'), findsOneWidget);

      // Tap Masuk -> opens LoginView
      await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginView), findsOneWidget);

      // Open RegisterView -> submit -> must direct back to LoginView (not logged in)
      await tester.tap(find.text('Daftar Sekarang'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterView), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Budi Santoso',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'budi@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'No. Telepon'),
        '081234567890',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Konfirmasi Password'),
        'password123',
      );
      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginView), findsOneWidget);
      expect(await storage.readToken(), isNull);

      // Now login -> should return to the Home/dashboard tab
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'budi@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeDashboardView), findsOneWidget);
      expect(find.text('All Produk'), findsOneWidget);
    },
  );
}

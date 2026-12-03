import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_mola/core/api_client.dart';
import 'package:project_mola/main.dart';
import 'package:project_mola/repositories/profile_repository.dart';
import 'package:project_mola/services/auth_service.dart';
import 'package:project_mola/views/login_view.dart';
import 'package:project_mola/views/register_view.dart';
import 'package:project_mola/views/widgets/login_background.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<void> clearToken() async => _token = null;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async => _token = token;
}

Map<String, dynamic> _registerSuccessJson() => <String, dynamic>{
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
    };

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('AuthService.register sends POST /register matching API spec', () async {
    late http.Request capturedReq;
    final service = AuthService(
      apiClient: ApiClient(
        httpClient: MockClient((req) async {
          capturedReq = req;
          return http.Response(jsonEncode(_registerSuccessJson()), 201);
        }),
      ),
    );

    final res = await service.register(
      name: 'Budi Santoso',
      email: 'budi@example.com',
      phone: '081234567890',
      password: 'password123',
      passwordConfirmation: 'password123',
    );

    expect(capturedReq.method, 'POST');
    expect(capturedReq.url.path.endsWith('/register'), isTrue);
    expect(capturedReq.headers['accept'], 'application/json');
    expect(capturedReq.headers['api-key'], 'moL@-2026');
    expect(capturedReq.headers['content-type'], contains('application/json'));
    expect(jsonDecode(capturedReq.body), <String, dynamic>{
      'name': 'Budi Santoso',
      'email': 'budi@example.com',
      'phone': '081234567890',
      'password': 'password123',
      'password_confirmation': 'password123',
    });

    expect(res.message, 'Registrasi berhasil.');
    expect(res.user.id, 14);
    expect(res.user.name, 'Budi Santoso');
    expect(res.user.email, 'budi@example.com');
    expect(res.user.role, 'customer');
  });

  testWidgets(
      'RegisterView validates inputs, submits POST /register, and returns to LoginView',
      (WidgetTester tester) async {
    Map<String, dynamic>? sentBody;

    final mockClient = MockClient((req) async {
      if (req.method == 'POST' && req.url.path.endsWith('/register')) {
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode(_registerSuccessJson()), 201);
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: mockClient),
        tokenStorage: _MemoryTokenStorage(),
        initialRoute: '/login',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginView), findsOneWidget);
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.byType(RegisterView), findsOneWidget);
    expect(find.byType(LoginBackground), findsOneWidget);

    // Validasi input kosong
    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('No. telepon wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(find.text('Konfirmasi password wajib diisi'), findsOneWidget);

    // Validasi konfirmasi password tidak cocok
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
      'tidaksama',
    );

    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);

    // Perbaiki konfirmasi password lalu submit
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Password'),
      'password123',
    );
    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(sentBody, <String, dynamic>{
      'name': 'Budi Santoso',
      'email': 'budi@example.com',
      'phone': '081234567890',
      'password': 'password123',
      'password_confirmation': 'password123',
    });
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.text('Registrasi berhasil.'), findsOneWidget);
  });

  testWidgets('RegisterView displays server validation errors on 422 response',
      (WidgetTester tester) async {
    final mockClient = MockClient((req) async {
      if (req.method == 'POST' && req.url.path.endsWith('/register')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': false,
            'message': 'Data registrasi tidak valid.',
            'errors': <String, dynamic>{
              'email': <String>['Email sudah digunakan.'],
              'phone': <String>['Nomor telepon sudah terdaftar.'],
            },
          }),
          422,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: mockClient),
        tokenStorage: _MemoryTokenStorage(),
        initialRoute: '/login',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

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

    expect(find.text('Data registrasi tidak valid.'), findsOneWidget);
    expect(find.text('Email sudah digunakan.'), findsOneWidget);
    expect(find.text('Nomor telepon sudah terdaftar.'), findsOneWidget);
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_mola/core/api_client.dart';
import 'package:project_mola/main.dart';
import 'package:project_mola/models/user_profile.dart';
import 'package:project_mola/repositories/profile_repository.dart';
import 'package:project_mola/services/profile_service.dart';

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

Map<String, dynamic> _profileResponse({String address = 'Jl. Sudirman No. 10'}) =>
    <String, dynamic>{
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
          'birth_date': '1998-05-20T00:00:00.000000Z',
          'avatar': null,
          'address': address,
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

  const token = '4|UtLtxXDHskNpQc5eGakewaNjF8tAacuksoaBgVKz918c7351';

  test('GET /profile and PUT /profile send api-key + Bearer token', () async {
    late http.Request lastReq;
    final service = ProfileService(
      apiClient: ApiClient(
        httpClient: MockClient((req) async {
          lastReq = req;
          return http.Response(jsonEncode(_profileResponse()), 200);
        }),
      ),
    );

    final profile = await service.fetchProfile(token);
    expect(lastReq.method, 'GET');
    expect(lastReq.headers['api-key'], 'moL@-2026');
    expect(lastReq.headers['authorization'], 'Bearer $token');
    expect(profile.name, 'Budi Santoso');
    expect(profile.city, 'Bandar Lampung');
    expect(profile.birthDate, '1998-05-20');
    expect(profile.formattedBirthDate, '20 Mei 1998');

    await service.updateProfile(
      token: token,
      request: const UpdateProfileRequest(address: 'Jl. Diponegoro No. 20'),
    );
    expect(lastReq.method, 'PUT');
    expect(
      jsonDecode(lastReq.body),
      <String, dynamic>{'address': 'Jl. Diponegoro No. 20'},
    );
  });

  test('Prepared POST/DELETE avatar endpoints work with multipart and DELETE',
      () async {
    late http.BaseRequest captured;
    final service = ProfileService(
      apiClient: ApiClient(
        httpClient: MockClient.streaming((req, body) async {
          captured = req;
          await body.drain<void>();
          return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode(_profileResponse()))),
            200,
          );
        }),
      ),
    );

    await service.uploadAvatar(
      token: token,
      fileBytes: Uint8List.fromList(<int>[1, 2, 3]),
      filename: 'foto.png',
    );
    expect(captured.method, 'POST');
    expect(captured.headers['content-type'], contains('multipart/form-data'));
    expect(captured.headers['content-type'], isNot(contains('application/json')));

    final msg = await service.deleteAvatar(token);
    expect(captured.method, 'DELETE');
    expect(msg, isNotEmpty);
  });

  testWidgets('Profile flow loads GET /profile and saves partial PUT /profile',
      (WidgetTester tester) async {
    var address = 'Jl. Sudirman No. 10';
    Map<String, dynamic>? sentPut;

    final mockClient = MockClient((req) async {
      if (req.method == 'GET' && req.url.path.endsWith('/profile')) {
        return http.Response(
          jsonEncode(_profileResponse(address: address)),
          200,
        );
      }
      if (req.method == 'PUT' && req.url.path.endsWith('/profile')) {
        sentPut = jsonDecode(req.body) as Map<String, dynamic>;
        address = (sentPut?['address'] as String?) ?? address;
        return http.Response(
          jsonEncode(<String, dynamic>{
            ..._profileResponse(address: address),
            'message': 'Profil berhasil diperbarui.',
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: mockClient),
        tokenStorage: _MemoryTokenStorage(token),
        initialRoute: '/profile',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsAtLeastNWidgets(1));
    expect(find.text('Jl. Sudirman No. 10'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsNothing);
    expect(find.text('Logout'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    final addressField = find.widgetWithText(TextFormField, 'Jl. Sudirman No. 10');
    await tester.ensureVisible(addressField);
    await tester.enterText(addressField, 'Jl. Diponegoro No. 20');

    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(sentPut, <String, dynamic>{'address': 'Jl. Diponegoro No. 20'});
    expect(find.text('Jl. Diponegoro No. 20'), findsOneWidget);
  });

  testWidgets('Avatar upload (POST /profile/avatar) and delete (DELETE /profile/avatar)',
      (WidgetTester tester) async {
    String? avatarPath;
    var uploaded = false;
    var deleted = false;

    final mockClient = MockClient.streaming((req, body) async {
      await body.drain<void>();

      if (req.method == 'GET' && req.url.path.endsWith('/profile')) {
        final json = _profileResponse();
        (json['data']['profile'] as Map<String, dynamic>)['avatar'] = avatarPath;
        return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode(json))),
          200,
        );
      }
      if (req.method == 'POST' && req.url.path.endsWith('/profile/avatar')) {
        uploaded = true;
        avatarPath = 'avatars/budi.jpg';
        final json = _profileResponse();
        (json['data']['profile'] as Map<String, dynamic>)['avatar'] = avatarPath;
        json['message'] = 'Foto profil berhasil diunggah.';
        return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode(json))),
          200,
        );
      }
      if (req.method == 'DELETE' && req.url.path.endsWith('/profile/avatar')) {
        deleted = true;
        avatarPath = null;
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode(<String, dynamic>{
                'success': true,
                'message': 'Foto profil berhasil dihapus.',
              }),
            ),
          ),
          200,
        );
      }
      return http.StreamedResponse(Stream.value(utf8.encode('{}')), 404);
    });

    var pickCount = 0;

    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: mockClient),
        tokenStorage: _MemoryTokenStorage(token),
        initialRoute: '/profile',
        onPickAvatar: () async {
          pickCount++;
          if (pickCount == 1) {
            return (
              bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
              filename: 'avatar.gif',
            );
          }
          return (
            bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
            filename: 'budi.jpg',
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    // Tap avatar initials to open options sheet -> pick invalid file first
    await tester.tap(find.text('BS'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Foto'), findsOneWidget);
    expect(find.text('Hapus Foto'), findsNothing);

    await tester.tap(find.text('Pilih Foto'));
    await tester.pumpAndSettle();

    // Preview dialog opens showing validation error and disabled Upload Foto
    expect(find.text('Preview Foto Profil'), findsOneWidget);
    expect(find.text('avatar.gif'), findsOneWidget);
    expect(
      find.text('Format avatar harus JPG, JPEG, PNG, atau WEBP.'),
      findsOneWidget,
    );
    final disabledUpload = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Upload Foto'),
    );
    expect(disabledUpload.onPressed, isNull);
    expect(uploaded, isFalse);

    // Replace photo via Ganti Foto -> now valid JPG
    await tester.tap(find.text('Ganti Foto'));
    await tester.pumpAndSettle();
    expect(find.text('budi.jpg'), findsOneWidget);
    expect(find.text('Siap diunggah (Format & ukuran valid)'), findsOneWidget);

    await tester.tap(find.text('Upload Foto'));
    await tester.pumpAndSettle();

    expect(uploaded, isTrue);
    expect(find.text('Foto profil berhasil diunggah.'), findsOneWidget);

    // Tap avatar again -> now Hapus Foto is available
    await tester.tap(find.byIcon(Icons.camera_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Foto'), findsOneWidget);

    await tester.tap(find.text('Hapus Foto'));
    await tester.pumpAndSettle();

    expect(deleted, isTrue);
    expect(find.text('Foto profil berhasil dihapus.'), findsOneWidget);
  });

  testWidgets('Shows token prompt when unauthenticated and supports Logout',
      (WidgetTester tester) async {
    final storage = _MemoryTokenStorage();
    final mockClient = MockClient((req) async {
      if (req.method == 'GET' && req.url.path.endsWith('/profile')) {
        return http.Response(jsonEncode(_profileResponse()), 200);
      }
      if (req.method == 'POST' && req.url.path.endsWith('/logout')) {
        return http.Response(
          jsonEncode(<String, dynamic>{'success': true, 'message': 'Logged out'}),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    await tester.pumpWidget(
      MolaStoreApp(
        apiClient: ApiClient(httpClient: mockClient),
        tokenStorage: storage,
        initialRoute: '/profile',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masukkan Token'), findsOneWidget);
    await tester.tap(find.text('Masukkan Token'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), token);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Budi Santoso'), findsAtLeastNWidgets(1));

    await tester.ensureVisible(find.text('Logout'));
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();

    expect(await storage.readToken(), isNull);
    expect(find.text('Budi Santoso'), findsNothing);
  });
}

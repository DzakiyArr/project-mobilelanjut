import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

/// Exception thrown when an API or network call fails.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const <String, String>{},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Shared REST client for Mola Store (`https://mola.forloop.my.id/api`).
class ApiClient {
  ApiClient({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  static const String baseUrl = 'https://mola.forloop.my.id/api';
  static const String serverOrigin = 'https://mola.forloop.my.id';
  static const String apiKey = 'moL@-2026';
  static const Duration timeout = Duration(seconds: 20);

  final http.Client _httpClient;

  static String? resolveAssetUrl(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return trimmed.startsWith('/')
        ? '$serverOrigin$trimmed'
        : '$serverOrigin/storage/$trimmed';
  }

  Uri _uri(String path, [Map<String, dynamic>? queryParameters]) {
    final baseUri = Uri.parse('$baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return baseUri;
    }
    final cleaned = <String, String>{};
    for (final entry in queryParameters.entries) {
      final value = entry.value?.toString().trim();
      if (value != null && value.isNotEmpty) {
        cleaned[entry.key] = value;
      }
    }
    if (cleaned.isEmpty) return baseUri;
    return baseUri.replace(
      queryParameters: <String, String>{
        ...baseUri.queryParameters,
        ...cleaned,
      },
    );
  }

  Map<String, String> _headers({
    String? token,
    bool isJson = false,
  }) {
    final cleanedToken = token
        ?.replaceFirst(
          RegExp(r'^(?:Bearer\s+)+', caseSensitive: false),
          '',
        )
        .trim();

    return <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
      'api-key': apiKey,
      if (isJson)
        HttpHeaders.contentTypeHeader: 'application/json; charset=UTF-8',
      if (cleanedToken != null && cleanedToken.isNotEmpty)
        HttpHeaders.authorizationHeader: 'Bearer $cleanedToken',
    };
  }

  Future<Map<String, dynamic>> get(
    String path, {
    String? token,
    Map<String, dynamic>? queryParameters,
  }) =>
      _run(
        () => _httpClient.get(
          _uri(path, queryParameters),
          headers: _headers(token: token),
        ),
      );

  Future<Map<String, dynamic>> post(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) =>
      _run(
        () => _httpClient.post(
          _uri(path),
          headers: _headers(token: token, isJson: true),
          body: body != null ? jsonEncode(body) : null,
        ),
      );

  Future<Map<String, dynamic>> put(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) =>
      _run(
        () => _httpClient.put(
          _uri(path),
          headers: _headers(token: token, isJson: true),
          body: body != null ? jsonEncode(body) : null,
        ),
      );

  Future<Map<String, dynamic>> delete(String path, {String? token}) => _run(
        () => _httpClient.delete(_uri(path), headers: _headers(token: token)),
      );

  /// Sends `multipart/form-data` with optional fields and file without setting
  /// JSON `Content-Type` so the HTTP client generates the multipart boundary.
  Future<Map<String, dynamic>> sendMultipart(
    String method,
    String path, {
    required String token,
    Map<String, String> fields = const <String, String>{},
    String? fileFieldName,
    List<int>? fileBytes,
    String? filename,
    MediaType? contentType,
  }) async {
    final request = http.MultipartRequest(method, _uri(path))
      ..headers.addAll(_headers(token: token))
      ..fields.addAll(fields);

    if (fileFieldName != null && fileBytes != null && filename != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          fileFieldName,
          fileBytes,
          filename: filename,
          contentType: contentType,
        ),
      );
    }

    try {
      final response = await (() async {
        final streamed = await _httpClient.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(timeout);

      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Koneksi ke server melebihi batas waktu.');
    } on SocketException {
      throw const ApiException('Tidak dapat terhubung ke server.');
    } on http.ClientException catch (e) {
      throw ApiException('Kesalahan jaringan: ${e.message}');
    }
  }

  /// Sends `multipart/form-data` without setting JSON `Content-Type` so the
  /// HTTP client automatically generates the multipart boundary.
  Future<Map<String, dynamic>> postMultipartFile(
    String path, {
    required String token,
    required String fieldName,
    required List<int> fileBytes,
    required String filename,
    MediaType? contentType,
  }) {
    return sendMultipart(
      'POST',
      path,
      token: token,
      fileFieldName: fieldName,
      fileBytes: fileBytes,
      filename: filename,
      contentType: contentType,
    );
  }

  Future<Map<String, dynamic>> _run(
    Future<http.Response> Function() send,
  ) async {
    try {
      final response = await send().timeout(timeout);
      return _decodeResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('Koneksi ke server melebihi batas waktu.');
    } on SocketException {
      throw const ApiException('Tidak dapat terhubung ke server.');
    } on http.ClientException catch (e) {
      throw ApiException('Kesalahan jaringan: ${e.message}');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    dynamic body;

    try {
      body = response.body.isNotEmpty
          ? jsonDecode(response.body)
          : null;
    } on FormatException {
      throw ApiException(
        'Respons server tidak dapat dibaca. Silakan coba lagi.',
        statusCode: response.statusCode,
      );
    }

    final payload =
        body is Map<String, dynamic> ? body : <String, dynamic>{};

    final ok = response.statusCode >= 200 &&
        response.statusCode < 300;

    if (ok && payload['success'] != false) {
      return payload;
    }

    final rawErrors = payload['errors'];
    final fieldErrors = <String, String>{};
    if (rawErrors is Map<String, dynamic>) {
      for (final entry in rawErrors.entries) {
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          fieldErrors[entry.key] = value.first.toString();
        } else if (value != null) {
          fieldErrors[entry.key] = value.toString();
        }
      }
    }

    final message = (payload['message'] as String?)?.trim();
    throw ApiException(
      (message != null && message.isNotEmpty)
          ? message
          : 'Permintaan gagal (${response.statusCode}).',
      statusCode: response.statusCode,
      fieldErrors: fieldErrors,
    );
  }
}

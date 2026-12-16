import 'dart:typed_data';

import 'package:http_parser/http_parser.dart';

import '../core/api_client.dart';
import '../models/product.dart';

class ProductService {
  ProductService({required this._apiClient});

  static const int maxImageBytes = 2 * 1024 * 1024;
  static const List<String> allowedImageExt = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  final ApiClient _apiClient;

  Future<ProductListResponse> fetchProducts({
    int page = 1,
    String? search,
    int? categoryId,
  }) async {
    final queryParameters = <String, String>{'page': '$page'};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }
    if (categoryId != null) {
      queryParameters['category_id'] = '$categoryId';
    }
    final json = await _apiClient.get(
      '/products',
      queryParameters: queryParameters,
    );
    return ProductListResponse.fromApiJson(json, requestedPage: page);
  }

  Future<Product> fetchProductDetail(int id) async {
    final json = await _apiClient.get('/products/$id');
    return Product.fromDetailApiJson(json);
  }

  /// Fetches all active categories across pages from `GET /categories`.
  Future<List<ProductCategory>> fetchCategories() async {
    final collected = <ProductCategory>[];
    final seenIds = <int>{};
    var page = 1;
    var lastPage = 1;

    do {
      final json = await _apiClient.get(
        '/categories',
        queryParameters: <String, String>{'page': '$page'},
      );
      final rawData = json['data'];
      final List<dynamic> items = rawData is List
          ? rawData
          : ((rawData is Map<String, dynamic> ? rawData['data'] : null)
                  as List<dynamic>? ??
              <dynamic>[]);

      for (final raw in items.whereType<Map<String, dynamic>>()) {
        final activeRaw = raw['is_active'];
        final isActive = activeRaw == null ||
            activeRaw == true ||
            activeRaw == 1 ||
            activeRaw == '1';
        if (!isActive) continue;
        final category = ProductCategory.fromJson(raw);
        if (category.id != 0 && seenIds.add(category.id)) {
          collected.add(category);
        }
      }

      final pagination = json['pagination'] ??
          (rawData is Map<String, dynamic> ? rawData : null) ??
          json['meta'];
      if (pagination is Map<String, dynamic>) {
        final rawLast = pagination['last_page'];
        final parsedLast =
            rawLast is int ? rawLast : int.tryParse('${rawLast ?? ''}');
        if (parsedLast != null && parsedLast >= 1) {
          lastPage = parsedLast;
        }
      }

      if (items.isEmpty) break;
      page++;
    } while (page <= lastPage);

    return collected;
  }

  static String? validateImageFile(Uint8List fileBytes, String filename) {
    if (fileBytes.isEmpty) {
      return 'File gambar produk tidak boleh kosong.';
    }
    if (fileBytes.length > maxImageBytes) {
      final sizeMb = (fileBytes.length / (1024 * 1024)).toStringAsFixed(2);
      return 'Ukuran gambar $sizeMb MB melebihi batas maksimal 2 MB.';
    }
    final ext = filename.contains('.')
        ? filename.split('.').last.toLowerCase()
        : '';
    if (!allowedImageExt.contains(ext)) {
      return 'Format gambar harus JPG, JPEG, PNG, atau WEBP.';
    }
    return null;
  }

  MediaType _mediaTypeFor(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  Future<({Product product, String message})> _submitProductMultipart(
    String method,
    String path, {
    required String token,
    required ProductRequest request,
    required String defaultMessage,
  }) async {
    Uint8List? imageBytes;
    String? imageFilename;
    MediaType? contentType;

    if (request.hasImage) {
      final bytes = request.imageBytes!;
      final filename = request.imageFilename!.trim();
      final validationError = validateImageFile(bytes, filename);
      if (validationError != null) {
        throw ApiException(validationError);
      }
      imageBytes = bytes;
      imageFilename = filename;
      contentType = _mediaTypeFor(filename);
    }

    final json = await _apiClient.sendMultipart(
      method,
      path,
      token: token,
      fields: request.toMultipartFields(),
      fileFieldName: imageBytes != null ? 'image' : null,
      fileBytes: imageBytes,
      filename: imageFilename,
      contentType: contentType,
    );

    final product = Product.fromDetailApiJson(json);
    final rawMessage = (json['message'] as String?)?.trim();
    return (
      product: product,
      message: (rawMessage != null && rawMessage.isNotEmpty)
          ? rawMessage
          : defaultMessage,
    );
  }

  /// `POST /products` (`multipart/form-data`, Admin token).
  Future<({Product product, String message})> createProduct({
    required String token,
    required ProductRequest request,
  }) {
    return _submitProductMultipart(
      'POST',
      '/products',
      token: token,
      request: request,
      defaultMessage: 'Produk berhasil ditambahkan.',
    );
  }

  /// `PUT /products/{id}` (`multipart/form-data`, Admin token).
  Future<({Product product, String message})> updateProduct({
    required String token,
    required int id,
    required ProductRequest request,
  }) {
    return _submitProductMultipart(
      'PUT',
      '/products/$id',
      token: token,
      request: request,
      defaultMessage: 'Produk berhasil diperbarui.',
    );
  }

  /// `DELETE /products/{id}` (Admin token).
  Future<String> deleteProduct({
    required String token,
    required int id,
  }) async {
    final json = await _apiClient.delete('/products/$id', token: token);
    final rawMessage = (json['message'] as String?)?.trim();
    return (rawMessage != null && rawMessage.isNotEmpty)
        ? rawMessage
        : 'Produk berhasil dihapus.';
  }
}

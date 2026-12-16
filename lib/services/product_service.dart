import '../core/api_client.dart';
import '../models/product.dart';

class ProductService {
  ProductService({required this._apiClient});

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
        final isActive =
            activeRaw == null || activeRaw == true || activeRaw == 1 || activeRaw == '1';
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
}

import '../core/api_client.dart';
import '../models/product.dart';

/// Service calling public product listing endpoint `GET /products`.
class ProductService {
  ProductService({required this._apiClient});

  final ApiClient _apiClient;

  /// Fetches paginated active products with optional search, category, and
  /// price filters via `GET /products`.
  Future<ProductListResponse> fetchProducts({
    int page = 1,
    ProductFilter filter = const ProductFilter(),
  }) async {
    final json = await _apiClient.get(
      '/products',
      queryParameters: filter.toQueryParameters(page: page),
    );
    return ProductListResponse.fromApiJson(json, requestedPage: page);
  }
}

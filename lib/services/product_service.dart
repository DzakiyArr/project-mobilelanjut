import '../core/api_client.dart';
import '../models/product.dart';

/// Service calling public product listing endpoint `GET /products`.
class ProductService {
  ProductService({required this._apiClient});

  final ApiClient _apiClient;

  /// Fetches paginated active products via `GET /products?page={page}`.
  Future<ProductListResponse> fetchProducts({int page = 1}) async {
    final json = await _apiClient.get(
      '/products',
      queryParameters: <String, String>{'page': '$page'},
    );
    return ProductListResponse.fromApiJson(json, requestedPage: page);
  }
}

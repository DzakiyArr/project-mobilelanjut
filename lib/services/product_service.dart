import '../core/api_client.dart';
import '../models/product.dart';

class ProductService {
  ProductService({required this._apiClient});

  final ApiClient _apiClient;

  Future<ProductListResponse> fetchProducts({int page = 1}) async {
    final json = await _apiClient.get(
      '/products',
      queryParameters: <String, String>{'page': '$page'},
    );
    return ProductListResponse.fromApiJson(json, requestedPage: page);
  }

  Future<Product> fetchProductDetail(int id) async {
    final json = await _apiClient.get('/products/$id');
    return Product.fromDetailApiJson(json);
  }
}
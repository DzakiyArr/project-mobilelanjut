import '../core/api_client.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import 'profile_repository.dart' show SharedPrefsTokenStorage, TokenStorage;

class ProductRepository {
  ProductRepository({
    required this._service,
    TokenStorage? tokenStorage,
  }) : _tokenStorage = tokenStorage ?? SharedPrefsTokenStorage();

  final ProductService _service;
  final TokenStorage _tokenStorage;

  Future<String> _requireToken() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Sesi admin belum tersedia. Silakan login kembali.',
        statusCode: 401,
      );
    }
    return token;
  }

  Future<ProductListResponse> getProducts({
    int page = 1,
    String? search,
    int? categoryId,
  }) {
    return _service.fetchProducts(
      page: page,
      search: search,
      categoryId: categoryId,
    );
  }

  Future<Product> getProductDetail(int id) {
    return _service.fetchProductDetail(id);
  }

  Future<List<ProductCategory>> getCategories() {
    return _service.fetchCategories();
  }

  Future<({Product product, String message})> createProduct(
    ProductRequest request,
  ) async {
    final token = await _requireToken();
    return _service.createProduct(token: token, request: request);
  }

  Future<({Product product, String message})> updateProduct({
    required int id,
    required ProductRequest request,
  }) async {
    final token = await _requireToken();
    return _service.updateProduct(token: token, id: id, request: request);
  }

  Future<String> deleteProduct(int id) async {
    final token = await _requireToken();
    return _service.deleteProduct(token: token, id: id);
  }
}

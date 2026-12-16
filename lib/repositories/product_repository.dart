import '../models/product.dart';
import '../services/product_service.dart';

class ProductRepository {
  ProductRepository({required this._service});

  final ProductService _service;

  Future<ProductListResponse> getProducts({int page = 1, String? search}) {
    return _service.fetchProducts(page: page, search: search);
  }

  Future<Product> getProductDetail(int id) {
    return _service.fetchProductDetail(id);
  }

  Future<List<ProductCategory>> getCategories() {
    return _service.fetchCategories();
  }
}

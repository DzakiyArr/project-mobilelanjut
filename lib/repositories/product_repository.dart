import '../models/product.dart';
import '../services/product_service.dart';

/// Repository for fetching paginated product lists.
class ProductRepository {
  ProductRepository({required this._service});

  final ProductService _service;

  Future<ProductListResponse> getProducts({int page = 1}) {
    return _service.fetchProducts(page: page);
  }
}

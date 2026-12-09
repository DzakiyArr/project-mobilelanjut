import '../models/product.dart';
import '../services/product_service.dart';

/// Repository for fetching paginated and filtered product lists.
class ProductRepository {
  ProductRepository({required this._service});

  final ProductService _service;

  Future<ProductListResponse> getProducts({
    int page = 1,
    ProductFilter filter = const ProductFilter(),
  }) {
    return _service.fetchProducts(page: page, filter: filter);
  }
}

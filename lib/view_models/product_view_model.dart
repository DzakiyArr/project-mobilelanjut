import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';

/// ViewModel for the main product dashboard (`GET /products`), managing
/// infinite-scroll pagination (10 items per page) and filters.
class ProductViewModel extends ChangeNotifier {
  ProductViewModel({required this._repository});

  final ProductRepository _repository;

  final List<Product> _products = <Product>[];
  List<Product> get products => List<Product>.unmodifiable(_products);

  PaginationMeta? _pagination;
  PaginationMeta? get pagination => _pagination;

  ProductFilter _filter = const ProductFilter();
  ProductFilter get filter => _filter;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  bool _hasLoadedOnce = false;
  bool get hasLoadedOnce => _hasLoadedOnce;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _loadMoreError;
  String? get loadMoreError => _loadMoreError;

  int _requestGeneration = 0;

  bool get hasMore => _pagination?.hasNextPage ?? false;

  int get totalProducts => _pagination?.total ?? _products.length;

  /// Fetches page 1 using the active [filter].
  Future<void> loadProducts({bool showLoading = true}) async {
    final generation = ++_requestGeneration;
    if (showLoading) {
      _isLoading = true;
    }
    _isLoadingMore = false;
    _errorMessage = null;
    _loadMoreError = null;
    notifyListeners();

    try {
      final response = await _repository.getProducts(
        page: 1,
        filter: _filter,
      );
      if (generation != _requestGeneration) return;
      _products
        ..clear()
        ..addAll(response.products);
      _pagination = response.pagination;
      _hasLoadedOnce = true;
    } on ApiException catch (e) {
      if (generation != _requestGeneration) return;
      _errorMessage = e.message;
    } on FormatException catch (e) {
      if (generation != _requestGeneration) return;
      _errorMessage = e.message;
    } catch (_) {
      if (generation != _requestGeneration) return;
      _errorMessage = 'Gagal memuat daftar produk.';
    } finally {
      if (generation == _requestGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Appends the next page of products when scrolling near the bottom.
  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !hasMore) return;

    final generation = _requestGeneration;
    final nextPage = (_pagination?.currentPage ?? 1) + 1;
    _isLoadingMore = true;
    _loadMoreError = null;
    notifyListeners();

    try {
      final response = await _repository.getProducts(
        page: nextPage,
        filter: _filter,
      );
      if (generation != _requestGeneration) return;

      final existingIds = _products.map((p) => p.id).toSet();
      for (final product in response.products) {
        if (existingIds.add(product.id)) {
          _products.add(product);
        }
      }
      _pagination = response.pagination;
    } on ApiException catch (e) {
      if (generation != _requestGeneration) return;
      _loadMoreError = e.message;
    } on FormatException catch (e) {
      if (generation != _requestGeneration) return;
      _loadMoreError = e.message;
    } catch (_) {
      if (generation != _requestGeneration) return;
      _loadMoreError = 'Gagal memuat produk berikutnya.';
    } finally {
      if (generation == _requestGeneration) {
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> applyCategory(int? categoryId) async {
    final nextCategory =
        categoryId == _filter.categoryId ? null : categoryId;
    _filter = nextCategory == null
        ? _filter.copyWith(clearCategory: true)
        : _filter.copyWith(categoryId: nextCategory);
    await loadProducts();
  }

  Future<void> applySearch(String keyword) async {
    final normalized = keyword.trim();
    if (normalized == _filter.search) return;
    _filter = _filter.copyWith(search: normalized);
    await loadProducts();
  }

  Future<void> applyPriceFilter({
    double? minPrice,
    double? maxPrice,
  }) async {
    final next = (minPrice == null && maxPrice == null)
        ? _filter.copyWith(clearPrice: true)
        : ProductFilter(
            search: _filter.search,
            categoryId: _filter.categoryId,
            minPrice: minPrice,
            maxPrice: maxPrice,
          );
    if (next == _filter) return;
    _filter = next;
    await loadProducts();
  }

  Future<void> applyFilters({
    int? categoryId,
    bool updateCategory = false,
    double? minPrice,
    double? maxPrice,
    bool updatePrice = false,
  }) async {
    var next = _filter;
    if (updateCategory) {
      next = categoryId == null
          ? next.copyWith(clearCategory: true)
          : next.copyWith(categoryId: categoryId);
    }
    if (updatePrice) {
      next = ProductFilter(
        search: next.search,
        categoryId: next.categoryId,
        minPrice: minPrice,
        maxPrice: maxPrice,
      );
    }
    if (next == _filter) return;
    _filter = next;
    await loadProducts();
  }

  Future<void> clearFilters() async {
    if (!_filter.hasActiveFilters) return;
    _filter = const ProductFilter();
    await loadProducts();
  }
}

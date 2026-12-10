import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';

class ProductViewModel extends ChangeNotifier {
  ProductViewModel({required this._repository});

  final ProductRepository _repository;

  final List<Product> _products = <Product>[];
  List<Product> get products => List<Product>.unmodifiable(_products);

  PaginationMeta? _pagination;
  PaginationMeta? get pagination => _pagination;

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
   
  Future<Product> getProductDetail(int id) async {
    final detail = await _repository.getProductDetail(id);
    final index = _products.indexWhere((item) => item.id == detail.id);
    if (index != -1) {
      _products[index] = detail;
      notifyListeners();
    }
    return detail;
  }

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
      final response = await _repository.getProducts(page: 1);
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

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !hasMore) return;

    final generation = _requestGeneration;
    final nextPage = (_pagination?.currentPage ?? 1) + 1;
    _isLoadingMore = true;
    _loadMoreError = null;
    notifyListeners();

    try {
      final response = await _repository.getProducts(page: nextPage);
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
}

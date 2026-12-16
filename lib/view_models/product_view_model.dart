import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';

class ProductViewModel extends ChangeNotifier {
  ProductViewModel({required this._repository});

  final ProductRepository _repository;

  final List<Product> _products = <Product>[];
  List<Product> get products => List<Product>.unmodifiable(_products);

  final List<ProductCategory> _categories = <ProductCategory>[];
  List<ProductCategory> get categories =>
      List<ProductCategory>.unmodifiable(_categories);

  bool _isLoadingCategories = false;
  bool get isLoadingCategories => _isLoadingCategories;

  PaginationMeta? _pagination;
  PaginationMeta? get pagination => _pagination;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  bool _hasLoadedOnce = false;
  bool get hasLoadedOnce => _hasLoadedOnce;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _loadMoreError;
  String? get loadMoreError => _loadMoreError;

  String? _actionErrorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  Map<String, String> _fieldErrors = const <String, String>{};
  String? fieldError(String field) => _fieldErrors[field];

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  int? _selectedCategoryId;
  int? get selectedCategoryId => _selectedCategoryId;

  int _requestGeneration = 0;

  bool get hasMore => _pagination?.hasNextPage ?? false;

  int get totalProducts => _pagination?.total ?? _products.length;

  int get activeProductCount => _products.where((p) => p.isActive).length;

  int get outOfStockCount => _products.where((p) => !p.isInStock).length;

  void clearActionFeedback({bool notify = true}) {
    _actionErrorMessage = null;
    _fieldErrors = const <String, String>{};
    if (notify) notifyListeners();
  }

  Future<Product> getProductDetail(int id) async {
    final detail = await _repository.getProductDetail(id);
    final index = _products.indexWhere((item) => item.id == detail.id);
    if (index != -1) {
      _products[index] = detail;
      notifyListeners();
    }
    return detail;
  }

  Future<void> loadCategories({bool forceRefresh = false}) async {
    if (_isLoadingCategories) return;
    if (!forceRefresh && _categories.isNotEmpty) return;

    _isLoadingCategories = true;
    notifyListeners();
    try {
      final fetched = await _repository.getCategories();
      if (fetched.isNotEmpty) {
        _categories
          ..clear()
          ..addAll(fetched);
      }
    } catch (_) {
      // Keep fallback/cached categories if fetching fails.
    } finally {
      _isLoadingCategories = false;
      notifyListeners();
    }
  }

  Future<void> selectCategory(int? categoryId) async {
    if (_selectedCategoryId == categoryId) return;
    _selectedCategoryId = categoryId;
    _products.clear();
    _pagination = null;
    await loadProducts();
  }

  /// Menambahkan produk baru ke server (`POST /products`).
  Future<({Product? product, String message})> createProduct(
    ProductRequest request,
  ) async {
    _isSaving = true;
    _actionErrorMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();

    try {
      final res = await _repository.createProduct(request);
      final saved = (res.product.imageUrl == null && request.hasImage)
          ? res.product.copyWith(
              localImageBytes: request.imageBytes,
              localImageName: request.imageFilename,
            )
          : res.product;

      _products.insert(0, saved);
      _hasLoadedOnce = true;
      if (_pagination != null) {
        _pagination = PaginationMeta(
          currentPage: _pagination!.currentPage,
          perPage: _pagination!.perPage,
          total: _pagination!.total + 1,
          lastPage: _pagination!.lastPage,
        );
      }
      return (product: saved, message: res.message);
    } on ApiException catch (e) {
      _actionErrorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return (product: null, message: e.message);
    } on FormatException catch (e) {
      _actionErrorMessage = e.message;
      return (product: null, message: e.message);
    } catch (_) {
      const msg = 'Gagal menambahkan produk.';
      _actionErrorMessage = msg;
      return (product: null, message: msg);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Memperbarui produk pada server (`PUT /products/{id}`).
  Future<({Product? product, String message})> updateProduct({
    required int id,
    required ProductRequest request,
  }) async {
    _isSaving = true;
    _actionErrorMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();

    try {
      final res = await _repository.updateProduct(id: id, request: request);
      final updated = (res.product.imageUrl == null && request.hasImage)
          ? res.product.copyWith(
              localImageBytes: request.imageBytes,
              localImageName: request.imageFilename,
            )
          : res.product;

      final index = _products.indexWhere((p) => p.id == id);
      if (index != -1) {
        _products[index] = updated;
      }
      return (product: updated, message: res.message);
    } on ApiException catch (e) {
      _actionErrorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return (product: null, message: e.message);
    } on FormatException catch (e) {
      _actionErrorMessage = e.message;
      return (product: null, message: e.message);
    } catch (_) {
      const msg = 'Gagal memperbarui produk.';
      _actionErrorMessage = msg;
      return (product: null, message: msg);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Menghapus produk dari server (`DELETE /products/{id}`).
  Future<({bool success, String message})> deleteProduct(int id) async {
    _isSaving = true;
    _actionErrorMessage = null;
    _fieldErrors = const <String, String>{};
    notifyListeners();

    try {
      final message = await _repository.deleteProduct(id);
      final removedIndex = _products.indexWhere((p) => p.id == id);
      if (removedIndex != -1) {
        _products.removeAt(removedIndex);
        if (_pagination != null && _pagination!.total > 0) {
          _pagination = PaginationMeta(
            currentPage: _pagination!.currentPage,
            perPage: _pagination!.perPage,
            total: _pagination!.total - 1,
            lastPage: _pagination!.lastPage,
          );
        }
      }
      return (success: true, message: message);
    } on ApiException catch (e) {
      _actionErrorMessage = e.message;
      return (success: false, message: e.message);
    } on FormatException catch (e) {
      _actionErrorMessage = e.message;
      return (success: false, message: e.message);
    } catch (_) {
      const msg = 'Gagal menghapus produk.';
      _actionErrorMessage = msg;
      return (success: false, message: msg);
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Mengubah status aktif/nonaktif produk melalui `PUT /products/{id}`.
  Future<({bool success, String message})> toggleProductActive(int id) async {
    final index = _products.indexWhere((p) => p.id == id);
    if (index == -1) {
      return (success: false, message: 'Produk tidak ditemukan.');
    }

    final current = _products[index];
    final res = await updateProduct(
      id: id,
      request: ProductRequest(isActive: !current.isActive),
    );
    return (success: res.product != null, message: res.message);
  }

  Future<void> loadProducts({
    String? search,
    bool showLoading = true,
  }) async {
    if (search != null) {
      final nextSearchQuery = search.trim();
      if (nextSearchQuery != _searchQuery) {
        _searchQuery = nextSearchQuery;
        _products.clear();
        _pagination = null;
      }
    }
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
        search: _searchQuery,
        categoryId: _selectedCategoryId,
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
        search: _searchQuery,
        categoryId: _selectedCategoryId,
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
}

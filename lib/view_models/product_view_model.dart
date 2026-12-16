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

  bool _hasLoadedOnce = false;
  bool get hasLoadedOnce => _hasLoadedOnce;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _loadMoreError;
  String? get loadMoreError => _loadMoreError;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  int? _selectedCategoryId;
  int? get selectedCategoryId => _selectedCategoryId;

  int _requestGeneration = 0;

  bool get hasMore => _pagination?.hasNextPage ?? false;

  int get totalProducts => _pagination?.total ?? _products.length;

  int get activeProductCount => _products.where((p) => p.isActive).length;

  int get outOfStockCount => _products.where((p) => !p.isInStock).length;

  String _slugify(String value) {
    final cleaned = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return cleaned.isEmpty ? 'produk' : cleaned;
  }

  /// Menambahkan produk baru ke daftar lokal (siap dihubungkan ke endpoint POST).
  Product addProduct({
    required String name,
    required double price,
    required int stock,
    ProductCategory? category,
    String? sku,
    String? description,
    double? weight,
    String? imageUrl,
    Uint8List? localImageBytes,
    String? localImageName,
    bool isActive = true,
  }) {
    final nextId = _products.isEmpty
        ? 1
        : _products.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1;
    final trimmedName = name.trim();
    final trimmedImage = imageUrl?.trim();
    final created = Product(
      id: nextId,
      name: trimmedName,
      slug: _slugify(trimmedName),
      sku: (sku?.trim().isNotEmpty ?? false) ? sku!.trim() : null,
      description:
          (description?.trim().isNotEmpty ?? false) ? description!.trim() : null,
      price: price,
      stock: stock,
      weight: weight,
      imageUrl: (trimmedImage?.isNotEmpty ?? false) ? trimmedImage : null,
      localImageBytes: localImageBytes,
      localImageName: localImageName,
      isActive: isActive,
      category: category,
    );

    _products.insert(0, created);
    _hasLoadedOnce = true;
    if (_pagination != null) {
      _pagination = PaginationMeta(
        currentPage: _pagination!.currentPage,
        perPage: _pagination!.perPage,
        total: _pagination!.total + 1,
        lastPage: _pagination!.lastPage,
      );
    }
    notifyListeners();
    return created;
  }

  /// Memperbarui data produk pada daftar lokal (siap dihubungkan ke endpoint PUT).
  Product? updateProduct(Product updated) {
    final index = _products.indexWhere((p) => p.id == updated.id);
    if (index == -1) return null;

    final normalized = updated.copyWith(
      name: updated.name.trim(),
      slug: _slugify(updated.name),
    );
    _products[index] = normalized;
    notifyListeners();
    return normalized;
  }

  /// Menghapus produk dari daftar lokal (siap dihubungkan ke endpoint DELETE).
  bool deleteProduct(int id) {
    final index = _products.indexWhere((p) => p.id == id);
    if (index == -1) return false;

    _products.removeAt(index);
    if (_pagination != null && _pagination!.total > 0) {
      _pagination = PaginationMeta(
        currentPage: _pagination!.currentPage,
        perPage: _pagination!.perPage,
        total: _pagination!.total - 1,
        lastPage: _pagination!.lastPage,
      );
    }
    notifyListeners();
    return true;
  }

  /// Mengubah status aktif/nonaktif produk.
  Product? toggleProductActive(int id) {
    final index = _products.indexWhere((p) => p.id == id);
    if (index == -1) return null;

    final updated = _products[index].copyWith(
      isActive: !_products[index].isActive,
    );
    _products[index] = updated;
    notifyListeners();
    return updated;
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

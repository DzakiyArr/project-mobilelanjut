import '../core/api_client.dart';

/// Category reference embedded on each product in `GET /products`.
class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    return ProductCategory(
      id: rawId is int ? rawId : int.tryParse('$rawId') ?? 0,
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
    );
  }
}

/// Product item returned by `GET /products`.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.price,
    required this.stock,
    required this.isActive,
    this.sku,
    this.description,
    this.weight,
    this.image,
    this.imageUrl,
    this.category,
  });

  final int id;
  final String name;
  final String slug;
  final String? sku;
  final String? description;
  final double price;
  final int stock;
  final double? weight;
  final String? image;
  final String? imageUrl;
  final bool isActive;
  final ProductCategory? category;

  String? get resolvedImageUrl =>
      ApiClient.resolveAssetUrl(imageUrl ?? image);

  bool get isSvgImage {
    final url = resolvedImageUrl?.toLowerCase().split('?').first ?? '';
    return url.endsWith('.svg');
  }

  bool get isInStock => stock > 0;

  String get formattedPrice => formatRupiah(price);

  static String formatRupiah(double value) {
    final rounded = value.round();
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    final prefix = rounded < 0 ? '-Rp ' : 'Rp ';
    return '$prefix$buffer';
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawPrice = json['price'];
    final rawStock = json['stock'];
    final rawWeight = json['weight'];
    final rawCategory = json['category'];

    return Product(
      id: rawId is int ? rawId : int.tryParse('$rawId') ?? 0,
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
      sku: json['sku']?.toString(),
      description: json['description'] as String?,
      price: rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse('$rawPrice') ?? 0,
      stock: rawStock is int ? rawStock : int.tryParse('$rawStock') ?? 0,
      weight: rawWeight == null
          ? null
          : (rawWeight is num
              ? rawWeight.toDouble()
              : double.tryParse('$rawWeight')),
      image: json['image'] as String?,
      imageUrl: json['image_url'] as String?,
      isActive: json['is_active'] is bool ? json['is_active'] as bool : true,
      category: rawCategory is Map<String, dynamic>
          ? ProductCategory.fromJson(rawCategory)
          : null,
    );
  }
}

/// Pagination metadata from `GET /products`.
class PaginationMeta {
  const PaginationMeta({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  bool get hasNextPage => currentPage < lastPage;

  factory PaginationMeta.fromJson(
    Map<String, dynamic>? json, {
    int fallbackCount = 0,
    int requestedPage = 1,
  }) {
    if (json == null) {
      return PaginationMeta(
        currentPage: requestedPage,
        perPage: fallbackCount > 0 ? fallbackCount : 10,
        total: fallbackCount,
        lastPage: requestedPage,
      );
    }

    int parseInt(dynamic value, int fallback) {
      if (value is int) return value;
      return int.tryParse('$value') ?? fallback;
    }

    final current = parseInt(json['current_page'], requestedPage);
    final last = parseInt(json['last_page'], current);
    return PaginationMeta(
      currentPage: current,
      perPage: parseInt(json['per_page'], 10),
      total: parseInt(json['total'], fallbackCount),
      lastPage: last < current ? current : last,
    );
  }
}

/// Response wrapper for `GET /products`.
class ProductListResponse {
  const ProductListResponse({
    required this.products,
    required this.pagination,
    required this.message,
  });

  final List<Product> products;
  final PaginationMeta pagination;
  final String message;

  factory ProductListResponse.fromApiJson(
    Map<String, dynamic> json, {
    int requestedPage = 1,
  }) {
    final rawData = json['data'];
    if (rawData is! List) {
      throw const FormatException('Format daftar produk tidak valid.');
    }

    final products = rawData
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();

    final rawPagination = json['pagination'];
    final pagination = PaginationMeta.fromJson(
      rawPagination is Map<String, dynamic> ? rawPagination : null,
      fallbackCount: products.length,
      requestedPage: requestedPage,
    );

    return ProductListResponse(
      products: products,
      pagination: pagination,
      message:
          (json['message'] as String?) ?? 'Daftar produk berhasil diambil.',
    );
  }
}

/// Filter parameters supported by `GET /products`.
class ProductFilter {
  const ProductFilter({
    this.search = '',
    this.categoryId,
    this.minPrice,
    this.maxPrice,
  });

  final String search;
  final int? categoryId;
  final double? minPrice;
  final double? maxPrice;

  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      categoryId != null ||
      minPrice != null ||
      maxPrice != null;

  bool get hasPriceFilter => minPrice != null || maxPrice != null;

  int get activeFilterCount {
    var count = 0;
    if (categoryId != null) count++;
    if (minPrice != null || maxPrice != null) count++;
    return count;
  }

  Map<String, String> toQueryParameters({required int page}) {
    final params = <String, String>{
      'page': '$page',
    };
    final trimmedSearch = search.trim();
    if (trimmedSearch.isNotEmpty) {
      params['search'] = trimmedSearch;
    }
    if (categoryId != null) {
      params['category_id'] = '$categoryId';
    }
    if (minPrice != null) {
      params['min_price'] = _formatNumberParam(minPrice!);
    }
    if (maxPrice != null) {
      params['max_price'] = _formatNumberParam(maxPrice!);
    }
    return params;
  }

  static String _formatNumberParam(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toString();
  }

  ProductFilter copyWith({
    String? search,
    int? categoryId,
    bool clearCategory = false,
    double? minPrice,
    double? maxPrice,
    bool clearPrice = false,
  }) {
    return ProductFilter(
      search: search ?? this.search,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      minPrice: clearPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearPrice ? null : (maxPrice ?? this.maxPrice),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductFilter &&
          runtimeType == other.runtimeType &&
          search == other.search &&
          categoryId == other.categoryId &&
          minPrice == other.minPrice &&
          maxPrice == other.maxPrice;

  @override
  int get hashCode => Object.hash(search, categoryId, minPrice, maxPrice);
}

/// Static category shortcut definitions for the dashboard filter strip.
class DashboardCategoryOption {
  const DashboardCategoryOption({
    required this.id,
    required this.label,
  });

  final int? id;
  final String label;
}

const List<DashboardCategoryOption> kDashboardCategories =
    <DashboardCategoryOption>[
  DashboardCategoryOption(id: null, label: 'Semua'),
  DashboardCategoryOption(id: 1, label: 'Elektronik'),
  DashboardCategoryOption(id: 2, label: 'Fashion'),
  DashboardCategoryOption(id: 3, label: 'Rumah'),
  DashboardCategoryOption(id: 4, label: 'Aksesoris'),
  DashboardCategoryOption(id: 5, label: 'Olahraga'),
  DashboardCategoryOption(id: 6, label: 'Dekorasi'),
];

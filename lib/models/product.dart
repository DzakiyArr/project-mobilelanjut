import 'dart:typed_data';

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
    this.localImageBytes,
    this.localImageName,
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
  final Uint8List? localImageBytes;
  final String? localImageName;
  final bool isActive;
  final ProductCategory? category;

  String? get resolvedImageUrl =>
      ApiClient.resolveAssetUrl(imageUrl ?? image);

  bool get hasImage =>
      (localImageBytes != null && localImageBytes!.isNotEmpty) ||
      (resolvedImageUrl != null && resolvedImageUrl!.isNotEmpty);

  bool get isSvgImage {
    final url = resolvedImageUrl?.toLowerCase().split('?').first ?? '';
    return url.endsWith('.svg');
  }

  bool get isInStock => stock > 0;

  String get formattedPrice => formatRupiah(price);

  String get formattedWeight {
    final w = weight;
    if (w == null || w <= 0) return '-';
    if (w >= 1000) {
      final kg = w / 1000;
      final label = kg == kg.roundToDouble()
          ? kg.round().toString()
          : kg.toStringAsFixed(1).replaceAll('.', ',');
      return '$label kg';
    }
    final label = w == w.roundToDouble()
        ? w.round().toString()
        : w.toStringAsFixed(1).replaceAll('.', ',');
    return '$label gr';
  }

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

  /// Parses `GET /products/{id}` response (`data` or `data.product`).
  factory Product.fromDetailApiJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    if (rawData is! Map<String, dynamic>) {
      throw const FormatException('Format detail produk tidak valid.');
    }
    final nested = rawData['product'];
    final productMap = nested is Map<String, dynamic> ? nested : rawData;
    return Product.fromJson(productMap);
  }

  Product copyWith({
    int? id,
    String? name,
    String? slug,
    String? sku,
    bool clearSku = false,
    String? description,
    bool clearDescription = false,
    double? price,
    int? stock,
    double? weight,
    bool clearWeight = false,
    String? image,
    String? imageUrl,
    Uint8List? localImageBytes,
    String? localImageName,
    bool clearImage = false,
    bool? isActive,
    ProductCategory? category,
    bool clearCategory = false,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      sku: clearSku ? null : (sku ?? this.sku),
      description: clearDescription ? null : (description ?? this.description),
      price: price ?? this.price,
      stock: stock ?? this.stock,
      weight: clearWeight ? null : (weight ?? this.weight),
      image: clearImage ? null : (image ?? this.image),
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      localImageBytes:
          clearImage ? null : (localImageBytes ?? this.localImageBytes),
      localImageName:
          clearImage ? null : (localImageName ?? this.localImageName),
      isActive: isActive ?? this.isActive,
      category: clearCategory ? null : (category ?? this.category),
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

/// Fallback category choices used when the API category list is unavailable.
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

/// Payload request `multipart/form-data` untuk `POST /products` dan
/// `PUT /products/{id}`.
class ProductRequest {
  const ProductRequest({
    this.categoryId,
    this.name,
    this.slug,
    this.sku,
    this.description,
    this.price,
    this.stock,
    this.weight,
    this.isActive,
    this.imageBytes,
    this.imageFilename,
  });

  final int? categoryId;
  final String? name;
  final String? slug;
  final String? sku;
  final String? description;
  final double? price;
  final int? stock;
  final double? weight;
  final bool? isActive;
  final Uint8List? imageBytes;
  final String? imageFilename;

  bool get hasImage =>
      imageBytes != null &&
      imageBytes!.isNotEmpty &&
      imageFilename != null &&
      imageFilename!.trim().isNotEmpty;

  String _formatNumber(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toString();

  Map<String, String> toMultipartFields() => <String, String>{
        if (categoryId != null) 'category_id': '$categoryId',
        'name': ?name,
        if (slug != null && slug!.isNotEmpty) 'slug': slug!,
        'sku': ?sku,
        'description': ?description,
        if (price != null) 'price': _formatNumber(price!),
        if (stock != null) 'stock': '$stock',
        if (weight != null) 'weight': _formatNumber(weight!),
        if (isActive != null) 'is_active': isActive! ? '1' : '0',
      };
}

import '../core/api_client.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.image,
    required this.isActive,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? image;
  final bool isActive;

  String? get imageUrl => ApiClient.resolveAssetUrl(image);

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    return CategoryModel(
      id: rawId is int ? rawId : int.tryParse('$rawId') ?? 0,
      name: (json['name'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
      description: json['description'] as String?,
      image: (json['image_url'] as String?) ?? (json['image'] as String?),
      isActive: json['is_active'] == true ||
          json['is_active'] == 1 ||
          json['is_active'] == '1',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        'description': description,
        'image': image,
        'is_active': isActive,
      };
}

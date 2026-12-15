import '../core/api_client.dart';
import '../models/category_model.dart';

class CategoryService {
  CategoryService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<List<CategoryModel>> getCategories({String? token}) async {
    final result = <CategoryModel>[];
    var page = 1;
    var lastPage = 1;

    while (page <= lastPage) {
      final body = await _api.get(
        '/categories',
        token: token,
        queryParameters: {'page': page},
      );
      final rawData = body['data'];
      final List items =
          rawData is List ? rawData : (rawData['data'] ?? <dynamic>[]);

      for (final item in items) {
        result.add(CategoryModel.fromJson(item as Map<String, dynamic>));
      }

      final pageInfo = body['pagination'] ?? body['meta'];
      if (pageInfo is Map && pageInfo['last_page'] != null) {
        lastPage = int.tryParse('${pageInfo['last_page']}') ?? lastPage;
      }
      if (items.isEmpty) break;
      page++;
    }

    return result;
  }

  Future<CategoryModel> saveCategory({
    required String token,
    int? id,
    required String name,
    String? slug,
    String? description,
    bool isActive = true,
  }) async {
    final payload = {
      'name': name,
      if (id != null || (slug != null && slug.isNotEmpty)) 'slug': slug ?? '',
      if (id != null || (description != null && description.isNotEmpty))
        'description': description,
      'is_active': isActive,
    };
    final body = id == null
        ? await _api.post('/categories', token: token, body: payload)
        : await _api.put('/categories/$id', token: token, body: payload);
    return CategoryModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> deleteCategory({required String token, required int id}) =>
      _api.delete('/categories/$id', token: token);
}

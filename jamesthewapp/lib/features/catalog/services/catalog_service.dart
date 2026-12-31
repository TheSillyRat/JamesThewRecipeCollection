import '../../../services/network/base_client.dart';
import '../../../shared/models/paged_result.dart';
import '../models/catalog_models.dart';

class CatalogApiService {
  final BaseClient _client;
  CatalogApiService(this._client);

  Future<List<CategoryModel>> getCategories() async {
    final raw = await _client.get('/categories');
    if (raw is! List) return [];
    return raw
        .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<PagedResult<RecipeCatalogItem>> getRecipesCatalog({
    int page = 1,
    int pageSize = 6,
    String? categorySlug,
    String? accessFilter,
    String? searchQuery,
  }) async {
    final params = <String, dynamic>{'page': page, 'pageSize': pageSize};
    if (categorySlug != null && categorySlug != 'all')
      params['category'] = categorySlug;
    if (accessFilter != null && accessFilter != 'all')
      params['access'] = accessFilter;
    if (searchQuery != null && searchQuery.trim().isNotEmpty)
      params['q'] = searchQuery.trim();

    final raw = await _client.get('/recipes', queryParameters: params);
    return PagedResult.fromJson(
      Map<String, dynamic>.from(raw as Map),
      RecipeCatalogItem.fromJson,
    );
  }

  Future<RecipeDetailPreview> getRecipeDetail(String idOrSlug) async {
    final raw = await _client.get('/recipes/$idOrSlug');
    return RecipeDetailPreview.fromJson(Map<String, dynamic>.from(raw as Map));
  }
}

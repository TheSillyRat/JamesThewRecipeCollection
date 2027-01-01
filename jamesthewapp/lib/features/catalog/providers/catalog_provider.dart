import 'dart:async';

import 'package:flutter/material.dart';

import '../../../shared/models/paged_result.dart';
import '../models/catalog_models.dart';
import '../services/catalog_service.dart';

class CatalogProvider extends ChangeNotifier {
  final CatalogApiService _service;
  CatalogProvider(this._service);

  static const int pageSize = 6;

  List<CategoryModel> _categories = [];
  List<RecipeCatalogItem> _recipes = [];

  int _currentPage = 1;
  int _totalCount = 0;
  int _totalPages = 1;
  bool _hasNextPage = false;

  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;

  String _selectedCategorySlug = 'all';
  String _accessFilter = 'all';
  String _searchQuery = '';
  Timer? _debounce;

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<RecipeCatalogItem> get recipes => List.unmodifiable(_recipes);
  int get currentPage => _currentPage;
  int get totalCount => _totalCount;
  int get totalPages => _totalPages;
  bool get hasNextPage => _hasNextPage;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get error => _error;
  String get selectedCategorySlug => _selectedCategorySlug;
  String get accessFilter => _accessFilter;
  String get searchQuery => _searchQuery;

  Future<PagedResult<RecipeCatalogItem>> _fetchPage(int page) =>
      _service.getRecipesCatalog(
        page: page,
        pageSize: pageSize,
        categorySlug: _selectedCategorySlug,
        accessFilter: _accessFilter,
        searchQuery: _searchQuery,
      );

  void _applyPage(PagedResult<RecipeCatalogItem> data, {bool append = false}) {
    if (append) {
      _recipes.addAll(data.items);
    } else {
      _recipes = List.of(data.items);
    }
    _currentPage = data.page;
    _totalCount = data.totalCount;
    _totalPages = data.totalPages;
    _hasNextPage = data.hasNextPage;
  }

  Future<void> loadInitial() async {
    _isLoading = true;
    _error = null;
    _currentPage = 1;
    notifyListeners();

    try {
      final (cats, pageData) = await (
        _service.getCategories(),
        _fetchPage(1),
      ).wait;
      _categories = cats;
      _applyPage(pageData);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadNextPage() async {
    if (_isLoading || _isLoadingMore || !_hasNextPage) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      _applyPage(await _fetchPage(_currentPage + 1), append: true);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> setCategory(String slug) async {
    if (_selectedCategorySlug == slug) return;
    _selectedCategorySlug = slug;
    await _reloadRecipesOnly();
  }

  Future<void> setAccessFilter(String filter) async {
    if (_accessFilter == filter) return;
    _accessFilter = filter;
    await _reloadRecipesOnly();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reloadRecipesOnly);
  }

  Future<void> _reloadRecipesOnly() async {
    _isLoading = true;
    _error = null;
    _currentPage = 1;
    notifyListeners();

    try {
      _applyPage(await _fetchPage(1));
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<RecipeDetailPreview> fetchDetail(String idOrSlug) =>
      _service.getRecipeDetail(idOrSlug);

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../shared/models/paged_result.dart';
import '../models/catalog_models.dart';
import '../services/catalog_service.dart';

class CatalogProvider extends ChangeNotifier {
  final CatalogApiService _service;
  final Duration debounceDuration;

  CatalogProvider(
    this._service, {
    this.debounceDuration = const Duration(milliseconds: 350),
  });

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
  int _requestSeq = 0;
  bool _disposed = false;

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

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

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
    _debounce?.cancel();
    final seq = ++_requestSeq;
    _isLoading = true;
    _isLoadingMore = false;
    _error = null;
    _currentPage = 1;
    _safeNotify();

    try {
      final (cats, pageData) = await (
        _service.getCategories(),
        _fetchPage(1),
      ).wait;
      if (_disposed || seq != _requestSeq) return;
      _categories = cats;
      _applyPage(pageData);
    } catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _error = e.toString();
      _recipes = [];
      _totalCount = 0;
      _totalPages = 1;
      _hasNextPage = false;
    } finally {
      if (!_disposed && seq == _requestSeq) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadNextPage() async {
    if (_isLoading || _isLoadingMore || !_hasNextPage) return;

    final seq = _requestSeq;
    _isLoadingMore = true;
    _error = null;
    _safeNotify();

    try {
      final next = await _fetchPage(_currentPage + 1);
      if (_disposed || seq != _requestSeq) return;
      _applyPage(next, append: true);
    } catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _error = e.toString();
    } finally {
      if (!_disposed && seq == _requestSeq) {
        _isLoadingMore = false;
        _safeNotify();
      }
    }
  }

  Future<void> setCategory(String slug) async {
    if (_selectedCategorySlug == slug) return;
    _debounce?.cancel();
    _selectedCategorySlug = slug;
    await _reloadRecipesOnly();
  }

  Future<void> setAccessFilter(String filter) async {
    if (_accessFilter == filter) return;
    _debounce?.cancel();
    _accessFilter = filter;
    await _reloadRecipesOnly();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _debounce?.cancel();
    _debounce = Timer(debounceDuration, _reloadRecipesOnly);
  }

  Future<void> _reloadRecipesOnly() async {
    final seq = ++_requestSeq;
    _isLoading = true;
    _isLoadingMore = false;
    _error = null;
    _currentPage = 1;
    _safeNotify();

    try {
      final pageData = await _fetchPage(1);
      if (_disposed || seq != _requestSeq) return;
      _applyPage(pageData);
    } catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _error = e.toString();
      _recipes = [];
      _totalCount = 0;
      _totalPages = 1;
      _hasNextPage = false;
    } finally {
      if (!_disposed && seq == _requestSeq) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  Future<RecipeDetailPreview> fetchDetail(String idOrSlug) =>
      _service.getRecipeDetail(idOrSlug);

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}

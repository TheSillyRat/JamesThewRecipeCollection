import 'dart:async';

import 'package:flutter/material.dart';

import '../models/tip_model.dart';
import '../services/tip_service.dart';

class TipsProvider extends ChangeNotifier {
  final TipsApiService _service;
  final Duration debounceDuration;

  TipsProvider(
    this._service, {
    this.debounceDuration = const Duration(milliseconds: 350),
  });

  List<TipModel> _tips = [];
  int _page = 1;
  int _totalCount = 0;
  bool _hasNextPage = false;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isMutating = false;
  String? _error;

  String _scope = 'all';
  String _searchQuery = '';
  Timer? _debounce;
  int _requestSeq = 0;
  bool _disposed = false;

  List<TipModel> get tips => List.unmodifiable(_tips);
  int get currentPage => _page;
  int get totalCount => _totalCount;
  bool get hasNextPage => _hasNextPage;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isMutating => _isMutating;
  String? get error => _error;
  String get scope => _scope;
  String get searchQuery => _searchQuery;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<T> _mutate<T>(Future<T> Function() action) async {
    _isMutating = true;
    _safeNotify();
    try {
      return await action();
    } finally {
      _isMutating = false;
      _safeNotify();
    }
  }

  Future<void> loadInitial({String? overrideScope}) async {
    _debounce?.cancel();
    if (overrideScope != null) _scope = overrideScope;
    final seq = ++_requestSeq;
    _isLoading = true;
    _isLoadingMore = false;
    _error = null;
    _page = 1;
    _safeNotify();

    try {
      final result = await _service.getTips(
        page: 1,
        pageSize: 10,
        scope: _scope,
        searchQuery: _searchQuery,
      );
      if (_disposed || seq != _requestSeq) return;
      _tips = List.of(result.items);
      _page = result.page;
      _totalCount = result.totalCount;
      _hasNextPage = result.hasNextPage;
    } catch (e) {
      if (_disposed || seq != _requestSeq) return;
      _error = e.toString();
      _tips = [];
      _page = 1;
      _totalCount = 0;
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
      final next = await _service.getTips(
        page: _page + 1,
        pageSize: 10,
        scope: _scope,
        searchQuery: _searchQuery,
      );
      if (_disposed || seq != _requestSeq) return;
      _tips.addAll(next.items);
      _page = next.page;
      _totalCount = next.totalCount;
      _hasNextPage = next.hasNextPage;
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

  Future<void> setScope(String newScope) async {
    if (_scope == newScope) return;
    _debounce?.cancel();
    _scope = newScope;
    await loadInitial();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _debounce?.cancel();
    _debounce = Timer(debounceDuration, loadInitial);
  }

  Future<TipModel> fetchFullTip(int id) => _service.getTipById(id);

  Future<TipModel> createTip(UpsertTipPayload payload) => _mutate(() async {
    final created = await _service.createTip(payload);
    await loadInitial();
    return created;
  });

  Future<TipModel> updateTip(int id, UpsertTipPayload payload) =>
      _mutate(() async {
        final updated = await _service.updateTip(id, payload);
        final idx = _tips.indexWhere((t) => t.id == id);
        if (idx >= 0) {
          _tips[idx] = updated;
        } else {
          await loadInitial();
        }
        return updated;
      });

  Future<void> deleteTip(int id) => _mutate(() async {
    await _service.deleteTip(id);
    _tips.removeWhere((t) => t.id == id);
    _totalCount = (_totalCount - 1).clamp(0, 999999);
  });

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}

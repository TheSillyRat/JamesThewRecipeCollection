import 'package:flutter/material.dart';
import '../models/feedback_models.dart';
import '../services/feedback_service.dart';

class AdminFeedbackProvider extends ChangeNotifier {
  final FeedbackApiService _service;
  AdminFeedbackProvider(this._service);

  List<FeedbackItemModel> _items = [];
  FeedbackSummaryModel _summary = FeedbackSummaryModel.empty();
  String _targetType = 'all';
  int? _ratingFilter;
  String _replyStatus = 'all';
  bool _isLoading = false;
  bool _isMutating = false;
  String? _error;

  List<FeedbackItemModel> get items => List.unmodifiable(_items);
  FeedbackSummaryModel get summary => _summary;
  String get targetType => _targetType;
  int? get ratingFilter => _ratingFilter;
  String get replyStatus => _replyStatus;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get error => _error;

  Future<void> load({String? targetType, int? rating, bool clearRating = false, String? replyStatus}) async {
    if (targetType != null) _targetType = targetType;
    if (clearRating) {
      _ratingFilter = null;
    } else if (rating != null) {
      _ratingFilter = rating;
    }
    if (replyStatus != null) _replyStatus = replyStatus;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final (sum, page) = await (
        _service.getAdminSummary(targetType: _targetType),
        _service.getAdminFeedback(
          targetType: _targetType,
          rating: _ratingFilter,
          replyStatus: _replyStatus,
        ),
      ).wait;
      _summary = sum;
      _items = List.of(page.items);
    } catch (e) {
      _error = e.toString();
      _items = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reply(int id, String chefReply) async {
    _isMutating = true;
    notifyListeners();
    try {
      final updated = await _service.replyFeedback(id, chefReply);
      final idx = _items.indexWhere((x) => x.id == id);
      if (idx >= 0) _items[idx] = updated;
      _summary = await _service.getAdminSummary(targetType: _targetType);
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> delete(int id) async {
    _isMutating = true;
    notifyListeners();
    try {
      await _service.deleteFeedback(id);
      _items.removeWhere((x) => x.id == id);
      _summary = await _service.getAdminSummary(targetType: _targetType);
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }
}

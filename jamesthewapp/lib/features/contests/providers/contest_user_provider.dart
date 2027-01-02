import 'package:flutter/material.dart';
import '../models/contest_user_models.dart';
import '../services/contest_user_service.dart';

class ContestUserProvider extends ChangeNotifier {
  final ContestUserApiService _service;
  ContestUserProvider(this._service);

  List<PublicContestModel> _contests = [];
  List<ContestEntryPublicModel> _myEntries = [];
  String _statusFilter = 'all';
  bool _isLoading = false;
  bool _isLoadingEntries = false;
  bool _isSubmitting = false;
  String? _error;

  List<PublicContestModel> get contests => List.unmodifiable(_contests);
  List<ContestEntryPublicModel> get myEntries => List.unmodifiable(_myEntries);
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  bool get isLoadingEntries => _isLoadingEntries;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;

  Future<void> loadContests({String? status}) async {
    if (status != null) _statusFilter = status;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _contests = await _service.getContests(status: _statusFilter);
    } catch (e) {
      _error = e.toString();
      _contests = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMyEntries() async {
    _isLoadingEntries = true;
    notifyListeners();

    try {
      _myEntries = await _service.getMyEntries();
    } catch (_) {
      _myEntries = [];
    } finally {
      _isLoadingEntries = false;
      notifyListeners();
    }
  }

  Future<ContestEntryPublicModel> submitEntry(
    int contestId,
    SubmitContestEntryPayload payload, {
    required bool isAuthenticated,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      final created = await _service.submitEntry(contestId, payload);
      await loadContests();
      if (isAuthenticated) {
        await loadMyEntries();
      }
      return created;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}

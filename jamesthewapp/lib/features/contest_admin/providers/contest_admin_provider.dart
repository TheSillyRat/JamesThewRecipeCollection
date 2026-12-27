import 'package:flutter/material.dart';
import '../../../core/events/announcement_sync_bus.dart';
import '../../announcements/models/announcement_model.dart';
import '../models/contest_admin_models.dart';
import '../services/contest_admin_service.dart';

class ContestAdminProvider extends ChangeNotifier {
  final ContestAdminApiService _service;
  final AnnouncementSyncBus _syncBus;

  ContestAdminProvider(this._service, this._syncBus);

  List<ContestAdminModel> _contests = [];
  List<ContestEntryReviewModel> _entries = [];
  bool _isLoading = false;
  bool _isLoadingEntries = false;
  bool _isMutating = false;
  String? _error;
  String _statusFilter = 'all';

  List<ContestAdminModel> get contests => List.unmodifiable(_contests);
  List<ContestEntryReviewModel> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;
  bool get isLoadingEntries => _isLoadingEntries;
  bool get isMutating => _isMutating;
  String? get error => _error;
  String get statusFilter => _statusFilter;

  Future<T> _mutate<T>(Future<T> Function() action) async {
    _isMutating = true;
    notifyListeners();
    try {
      return await action();
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }

  Future<void> loadContests() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _contests = await _service.getContests(statusFilter: _statusFilter);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setStatusFilter(String filter) async {
    if (_statusFilter == filter) return;
    _statusFilter = filter;
    await loadContests();
  }

  Future<ContestAdminModel> createContest(UpsertContestPayload payload) => _mutate(() async {
        final created = await _service.createContest(payload);
        await loadContests();
        return created;
      });

  Future<ContestAdminModel> updateContest(int id, UpsertContestPayload payload) => _mutate(() async {
        final updated = await _service.updateContest(id, payload);
        await loadContests();
        return updated;
      });

  Future<ContestAdminModel> transitionStatus(int id, String targetStatus) => _mutate(() async {
        final updated = await _service.updateStatus(id, targetStatus);
        final idx = _contests.indexWhere((c) => c.id == id);
        if (idx >= 0) _contests[idx] = updated;
        return updated;
      });

  Future<void> deleteContest(int id) => _mutate(() async {
        await _service.deleteContest(id);
        _contests.removeWhere((c) => c.id == id);
      });

  Future<void> loadEntries(int contestId) async {
    _isLoadingEntries = true;
    _error = null;
    notifyListeners();
    try {
      _entries = await _service.getEntries(contestId);
    } catch (e) {
      _error = e.toString();
      _entries = [];
    } finally {
      _isLoadingEntries = false;
      notifyListeners();
    }
  }

  Future<ContestEntryReviewModel> judgeEntry(int contestId, int entryId, JudgeEntryPayload payload) =>
      _mutate(() async {
        final updated = await _service.judgeEntry(contestId, entryId, payload);
        final idx = _entries.indexWhere((e) => e.id == entryId);
        if (idx >= 0) _entries[idx] = updated;
        await loadContests();
        return updated;
      });

  Future<AnnouncementModel> selectWinnerAndPublish(int contestId, AnnounceWinnerPayload payload) =>
      _mutate(() async {
        final published = await _service.announceWinner(contestId, payload);
        _syncBus.publish(published);
        await Future.wait([loadEntries(contestId), loadContests()]);
        return published;
      });
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/events/announcement_sync_bus.dart';
import '../models/announcement_model.dart';
import '../services/announcement_service.dart';

class AnnouncementsProvider extends ChangeNotifier {
  final AnnouncementApiService _service;
  final AnnouncementSyncBus _syncBus;
  late final StreamSubscription<AnnouncementModel> _syncSub;

  AnnouncementsProvider(this._service, this._syncBus) {
    _syncSub = _syncBus.stream.listen(_onLiveAnnouncement);
  }

  List<AnnouncementModel> _items = [];
  bool _isLoading = false;
  String? _error;
  int _unreadCount = 0;
  AnnouncementModel? _justPublished;

  List<AnnouncementModel> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get unreadCount => _unreadCount;
  AnnouncementModel? get justPublished => _justPublished;

  void _onLiveAnnouncement(AnnouncementModel item) {
    _items
      ..removeWhere((a) => a.id == item.id)
      ..insert(0, item);
    _justPublished = item;
    _unreadCount += 1;
    notifyListeners();
  }

  void markLiveBannerSeen() {
    if (_unreadCount == 0 && _justPublished == null) return;
    _unreadCount = 0;
    notifyListeners();
  }

  void dismissLiveBanner() {
    _justPublished = null;
    _unreadCount = 0;
    notifyListeners();
  }

  Future<void> loadAnnouncements() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _service.getAnnouncements(page: 1, pageSize: 30);
      _items = List<AnnouncementModel>.from(result.items);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _syncSub.cancel();
    super.dispose();
  }
}

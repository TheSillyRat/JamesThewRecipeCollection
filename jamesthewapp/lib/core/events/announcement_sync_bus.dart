import 'dart:async';

import '../../features/announcements/models/announcement_model.dart';

class AnnouncementSyncBus {
  final _controller = StreamController<AnnouncementModel>.broadcast();

  Stream<AnnouncementModel> get stream => _controller.stream;

  void publish(AnnouncementModel announcement) {
    if (!_controller.isClosed) _controller.add(announcement);
  }

  void dispose() => _controller.close();
}

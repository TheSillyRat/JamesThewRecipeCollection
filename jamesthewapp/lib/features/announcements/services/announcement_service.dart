import '../../../services/network/base_client.dart';
import '../../../shared/models/paged_result.dart';
import '../models/announcement_model.dart';

class AnnouncementApiService {
  final BaseClient _client;
  AnnouncementApiService(this._client);

  Future<PagedResult<AnnouncementModel>> getAnnouncements({
    int page = 1,
    int pageSize = 20,
  }) async {
    final raw = await _client.get(
      '/announcements',
      queryParameters: {'page': page, 'pageSize': pageSize},
    );
    return PagedResult.fromJson(
      Map<String, dynamic>.from(raw as Map),
      AnnouncementModel.fromJson,
    );
  }
}

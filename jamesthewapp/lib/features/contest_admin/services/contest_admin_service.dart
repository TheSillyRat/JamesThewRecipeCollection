import '../../../services/network/base_client.dart';
import '../../announcements/models/announcement_model.dart';
import '../models/contest_admin_models.dart';

class ContestAdminApiService {
  final BaseClient _client;
  ContestAdminApiService(this._client);

  Future<List<ContestAdminModel>> getContests({String? statusFilter}) async {
    final params = <String, dynamic>{};
    if (statusFilter != null && statusFilter != 'all')
      params['status'] = statusFilter;
    final raw = await _client.get('/admin/contests', queryParameters: params);
    if (raw is! List) return [];
    return raw
        .map(
          (e) =>
              ContestAdminModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<ContestAdminModel> createContest(UpsertContestPayload payload) async =>
      ContestAdminModel.fromJson(
        Map<String, dynamic>.from(
          await _client.post('/admin/contests', data: payload.toJson()) as Map,
        ),
      );

  Future<ContestAdminModel> updateContest(
    int id,
    UpsertContestPayload payload,
  ) async => ContestAdminModel.fromJson(
    Map<String, dynamic>.from(
      await _client.put('/admin/contests/$id', data: payload.toJson()) as Map,
    ),
  );

  Future<ContestAdminModel> updateStatus(int id, String targetStatus) async =>
      ContestAdminModel.fromJson(
        Map<String, dynamic>.from(
          await _client.patch(
            '/admin/contests/$id/status',
            data: {'status': targetStatus},
          ) as Map,
        ),
      );

  Future<void> deleteContest(int id) => _client.delete('/admin/contests/$id');

  Future<List<ContestEntryReviewModel>> getEntries(int contestId) async {
    final raw = await _client.get('/admin/contests/$contestId/entries');
    if (raw is! List) return [];
    return raw
        .map(
          (e) => ContestEntryReviewModel.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();
  }

  Future<ContestEntryReviewModel> judgeEntry(
    int contestId,
    int entryId,
    JudgeEntryPayload payload,
  ) async => ContestEntryReviewModel.fromJson(
    Map<String, dynamic>.from(
      await _client.patch(
        '/admin/contests/$contestId/entries/$entryId/judge',
        data: payload.toJson(),
      ) as Map,
    ),
  );

  Future<AnnouncementModel> announceWinner(
    int contestId,
    AnnounceWinnerPayload payload,
  ) async => AnnouncementModel.fromJson(
    Map<String, dynamic>.from(
      await _client.post(
        '/admin/contests/$contestId/announce-winner',
        data: payload.toJson(),
      ) as Map,
    ),
  );
}

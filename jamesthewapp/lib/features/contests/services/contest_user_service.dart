import '../../../services/network/base_client.dart';
import '../models/contest_user_models.dart';

class ContestUserApiService {
  final BaseClient _client;
  ContestUserApiService(this._client);

  Future<List<PublicContestModel>> getContests({String status = 'all'}) async {
    final raw = await _client.get('/contests', queryParameters: {'status': status});
    if (raw is! List) return [];
    return raw.map((e) => PublicContestModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<List<ContestEntryPublicModel>> getMyEntries() async {
    final raw = await _client.get('/contests/my-entries');
    if (raw is! List) return [];
    return raw.map((e) => ContestEntryPublicModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<ContestEntryPublicModel> submitEntry(int contestId, SubmitContestEntryPayload payload) async {
    final raw = await _client.post('/contests/$contestId/entries', data: payload.toJson());
    return ContestEntryPublicModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }
}

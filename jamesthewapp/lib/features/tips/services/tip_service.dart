import '../../../services/network/base_client.dart';
import '../../../shared/models/paged_result.dart';
import '../models/tip_model.dart';

class TipsApiService {
  final BaseClient _client;
  TipsApiService(this._client);

  Future<PagedResult<TipModel>> getTips({
    int page = 1,
    int pageSize = 10,
    String scope = 'all',
    String? searchQuery,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
      'scope': scope,
    };
    if (searchQuery != null && searchQuery.trim().isNotEmpty)
      params['q'] = searchQuery.trim();

    final raw = await _client.get('/tips', queryParameters: params);
    return PagedResult.fromJson(
      Map<String, dynamic>.from(raw as Map),
      TipModel.fromJson,
    );
  }

  Future<TipModel> getTipById(int id) async => TipModel.fromJson(
    Map<String, dynamic>.from(await _client.get('/tips/$id') as Map),
  );

  Future<TipModel> createTip(UpsertTipPayload payload) async =>
      TipModel.fromJson(
        Map<String, dynamic>.from(
          await _client.post('/tips', data: payload.toJson()) as Map,
        ),
      );

  Future<TipModel> updateTip(int id, UpsertTipPayload payload) async =>
      TipModel.fromJson(
        Map<String, dynamic>.from(
          await _client.put('/tips/$id', data: payload.toJson()) as Map,
        ),
      );

  Future<void> deleteTip(int id) => _client.delete('/tips/$id');
}

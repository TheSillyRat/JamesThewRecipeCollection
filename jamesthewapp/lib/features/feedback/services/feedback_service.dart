import '../../../services/network/base_client.dart';
import '../../../shared/models/paged_result.dart';
import '../models/feedback_models.dart';

class FeedbackApiService {
  final BaseClient _client;
  FeedbackApiService(this._client);

  Future<(FeedbackSummaryModel, PagedResult<FeedbackItemModel>)> getRecipeFeedback(
    int recipeId, {
    int page = 1,
    int pageSize = 10,
  }) async {
    final raw = Map<String, dynamic>.from(
      await _client.get('/recipes/$recipeId/feedback', queryParameters: {'page': page, 'pageSize': pageSize}) as Map,
    );
    final summary = FeedbackSummaryModel.fromJson(Map<String, dynamic>.from(raw['summary'] as Map? ?? {}));
    final pageData = PagedResult.fromJson(
      Map<String, dynamic>.from(raw['page'] as Map? ?? {}),
      FeedbackItemModel.fromJson,
    );
    return (summary, pageData);
  }

  Future<FeedbackItemModel> createFeedback(CreateFeedbackPayload payload) async {
    final raw = await _client.post('/feedback', data: payload.toJson());
    return FeedbackItemModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<PagedResult<FeedbackItemModel>> getAdminFeedback({
    String targetType = 'all',
    int? recipeId,
    int? rating,
    String replyStatus = 'all',
    String? query,
    int page = 1,
    int pageSize = 20,
  }) async {
    final params = <String, dynamic>{
      'targetType': targetType,
      'replyStatus': replyStatus,
      'page': page,
      'pageSize': pageSize,
    };
    if (recipeId != null) params['recipeId'] = recipeId;
    if (rating != null) params['rating'] = rating;
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();

    final raw = await _client.get('/admin/feedback', queryParameters: params);
    return PagedResult.fromJson(Map<String, dynamic>.from(raw as Map), FeedbackItemModel.fromJson);
  }

  Future<FeedbackSummaryModel> getAdminSummary({String targetType = 'all', int? recipeId}) async {
    final params = <String, dynamic>{'targetType': targetType};
    if (recipeId != null) params['recipeId'] = recipeId;
    final raw = await _client.get('/admin/feedback/summary', queryParameters: params);
    return FeedbackSummaryModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<FeedbackItemModel> replyFeedback(int id, String chefReply) async {
    final raw = await _client.patch('/admin/feedback/$id/reply', data: {'chefReply': chefReply.trim()});
    return FeedbackItemModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> deleteFeedback(int id) => _client.delete('/admin/feedback/$id');
}

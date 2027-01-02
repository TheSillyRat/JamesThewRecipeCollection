class FeedbackItemModel {
  final int id;
  final String targetType;
  final int? recipeId;
  final String? recipeSlug;
  final String? recipeTitle;
  final int? userId;
  final String authorName;
  final String? authorEmail;
  final bool isGuest;
  final int rating;
  final String comment;
  final String? imageUrl;
  final String? chefReply;
  final DateTime? repliedAt;
  final DateTime createdAt;

  const FeedbackItemModel({
    required this.id,
    required this.targetType,
    this.recipeId,
    this.recipeSlug,
    this.recipeTitle,
    this.userId,
    required this.authorName,
    this.authorEmail,
    required this.isGuest,
    required this.rating,
    required this.comment,
    this.imageUrl,
    this.chefReply,
    this.repliedAt,
    required this.createdAt,
  });

  factory FeedbackItemModel.fromJson(Map<String, dynamic> json) => FeedbackItemModel(
        id: (json['id'] as num).toInt(),
        targetType: json['targetType'] as String? ?? 'Recipe',
        recipeId: (json['recipeId'] as num?)?.toInt(),
        recipeSlug: json['recipeSlug'] as String?,
        recipeTitle: json['recipeTitle'] as String?,
        userId: (json['userId'] as num?)?.toInt(),
        authorName: json['authorName'] as String? ?? 'Guest',
        authorEmail: json['authorEmail'] as String?,
        isGuest: json['isGuest'] as bool? ?? false,
        rating: (json['rating'] as num?)?.toInt() ?? 5,
        comment: json['comment'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
        chefReply: json['chefReply'] as String?,
        repliedAt: json['repliedAt'] != null ? DateTime.tryParse(json['repliedAt'] as String) : null,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class FeedbackSummaryModel {
  final int totalCount;
  final int recipeFeedbackCount;
  final int siteFeedbackCount;
  final int unrepliedCount;
  final double averageRating;
  final Map<int, int> ratingBreakdown;

  const FeedbackSummaryModel({
    required this.totalCount,
    required this.recipeFeedbackCount,
    required this.siteFeedbackCount,
    required this.unrepliedCount,
    required this.averageRating,
    required this.ratingBreakdown,
  });

  factory FeedbackSummaryModel.empty() => const FeedbackSummaryModel(
        totalCount: 0,
        recipeFeedbackCount: 0,
        siteFeedbackCount: 0,
        unrepliedCount: 0,
        averageRating: 0,
        ratingBreakdown: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
      );

  factory FeedbackSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawMap = json['ratingBreakdown'] as Map? ?? {};
    final parsed = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    rawMap.forEach((k, v) {
      final key = int.tryParse('$k');
      if (key != null && key >= 1 && key <= 5) {
        parsed[key] = (v as num?)?.toInt() ?? 0;
      }
    });

    return FeedbackSummaryModel(
      totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
      recipeFeedbackCount: (json['recipeFeedbackCount'] as num?)?.toInt() ?? 0,
      siteFeedbackCount: (json['siteFeedbackCount'] as num?)?.toInt() ?? 0,
      unrepliedCount: (json['unrepliedCount'] as num?)?.toInt() ?? 0,
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0,
      ratingBreakdown: parsed,
    );
  }
}

class CreateFeedbackPayload {
  final String targetType;
  final int? recipeId;
  final int rating;
  final String comment;
  final String? guestName;
  final String? guestEmail;

  const CreateFeedbackPayload({
    required this.targetType,
    this.recipeId,
    required this.rating,
    required this.comment,
    this.guestName,
    this.guestEmail,
  });

  Map<String, dynamic> toJson() => {
        'targetType': targetType,
        'recipeId': recipeId,
        'rating': rating,
        'comment': comment,
        'guestName': guestName,
        'guestEmail': guestEmail,
      };
}

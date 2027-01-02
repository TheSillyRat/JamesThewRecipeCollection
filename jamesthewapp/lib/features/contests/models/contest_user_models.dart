class ContestWinnerSummary {
  final int winnerEntryId;
  final String winnerDisplayName;
  final bool isGuestWinner;
  final String winningDishTitle;
  final String headline;
  final String chefNotes;
  final int? totalScore;
  final DateTime publishedAt;

  const ContestWinnerSummary({
    required this.winnerEntryId,
    required this.winnerDisplayName,
    required this.isGuestWinner,
    required this.winningDishTitle,
    required this.headline,
    required this.chefNotes,
    this.totalScore,
    required this.publishedAt,
  });

  factory ContestWinnerSummary.fromJson(Map<String, dynamic> json) => ContestWinnerSummary(
        winnerEntryId: (json['winnerEntryId'] as num?)?.toInt() ?? 0,
        winnerDisplayName: json['winnerDisplayName'] as String? ?? 'Winner',
        isGuestWinner: json['isGuestWinner'] as bool? ?? false,
        winningDishTitle: json['winningDishTitle'] as String? ?? '',
        headline: json['headline'] as String? ?? '',
        chefNotes: json['chefNotes'] as String? ?? '',
        totalScore: (json['totalScore'] as num?)?.toInt(),
        publishedAt: DateTime.tryParse(json['publishedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class PublicContestModel {
  final int id;
  final String entryType;
  final String status;
  final DateTime submissionStartAt;
  final DateTime submissionEndAt;
  final String title;
  final String description;
  final String? prizeInfo;
  final int entryCount;
  final bool canSubmit;
  final bool hasUserSubmitted;
  final ContestWinnerSummary? winnerAnnouncement;

  const PublicContestModel({
    required this.id,
    required this.entryType,
    required this.status,
    required this.submissionStartAt,
    required this.submissionEndAt,
    required this.title,
    required this.description,
    this.prizeInfo,
    required this.entryCount,
    required this.canSubmit,
    required this.hasUserSubmitted,
    this.winnerAnnouncement,
  });

  bool get isRecipeContest => entryType.toLowerCase() == 'recipe';

  factory PublicContestModel.fromJson(Map<String, dynamic> json) => PublicContestModel(
        id: (json['id'] as num).toInt(),
        entryType: json['entryType'] as String? ?? 'Recipe',
        status: json['status'] as String? ?? 'Upcoming',
        submissionStartAt: DateTime.tryParse(json['submissionStartAt'] as String? ?? '') ?? DateTime.now(),
        submissionEndAt: DateTime.tryParse(json['submissionEndAt'] as String? ?? '') ?? DateTime.now(),
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        prizeInfo: json['prizeInfo'] as String?,
        entryCount: (json['entryCount'] as num?)?.toInt() ?? 0,
        canSubmit: json['canSubmit'] as bool? ?? false,
        hasUserSubmitted: json['hasUserSubmitted'] as bool? ?? false,
        winnerAnnouncement: json['winnerAnnouncement'] is Map
            ? ContestWinnerSummary.fromJson(Map<String, dynamic>.from(json['winnerAnnouncement'] as Map))
            : null,
      );
}

class ContestEntryPublicModel {
  final int id;
  final int contestId;
  final String contestTitle;
  final String entryType;
  final String title;
  final String participantName;
  final bool isGuest;
  final List<String> ingredients;
  final List<String> steps;
  final String? tipContent;
  final String? imageUrl;
  final int? totalScore;
  final String? chefJudgeNotes;
  final bool isWinner;
  final DateTime submittedAt;

  const ContestEntryPublicModel({
    required this.id,
    required this.contestId,
    required this.contestTitle,
    required this.entryType,
    required this.title,
    required this.participantName,
    required this.isGuest,
    required this.ingredients,
    required this.steps,
    this.tipContent,
    this.imageUrl,
    this.totalScore,
    this.chefJudgeNotes,
    required this.isWinner,
    required this.submittedAt,
  });

  factory ContestEntryPublicModel.fromJson(Map<String, dynamic> json) => ContestEntryPublicModel(
        id: (json['id'] as num).toInt(),
        contestId: (json['contestId'] as num?)?.toInt() ?? 0,
        contestTitle: json['contestTitle'] as String? ?? '',
        entryType: json['entryType'] as String? ?? 'Recipe',
        title: json['title'] as String? ?? '',
        participantName: json['participantName'] as String? ?? '',
        isGuest: json['isGuest'] as bool? ?? false,
        ingredients: (json['ingredients'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        steps: (json['steps'] as List<dynamic>? ?? []).map((e) => '$e').toList(),
        tipContent: json['tipContent'] as String?,
        imageUrl: json['imageUrl'] as String?,
        totalScore: (json['totalScore'] as num?)?.toInt(),
        chefJudgeNotes: json['chefJudgeNotes'] as String?,
        isWinner: json['isWinner'] as bool? ?? false,
        submittedAt: DateTime.tryParse(json['submittedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class SubmitContestEntryPayload {
  final String title;
  final List<String>? ingredients;
  final List<String>? steps;
  final String? tipContent;
  final String? imageUrl;
  final String? guestName;
  final String? guestEmail;
  final String? guestPhone;

  const SubmitContestEntryPayload({
    required this.title,
    this.ingredients,
    this.steps,
    this.tipContent,
    this.imageUrl,
    this.guestName,
    this.guestEmail,
    this.guestPhone,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'ingredients': ingredients,
        'steps': steps,
        'tipContent': tipContent,
        'imageUrl': imageUrl,
        'guestName': guestName,
        'guestEmail': guestEmail,
        'guestPhone': guestPhone,
      };
}

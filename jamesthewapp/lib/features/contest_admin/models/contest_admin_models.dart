import 'dart:convert';

class ContestAdminModel {
  final int id;
  final String entryType;
  final String status;
  final DateTime submissionStartAt;
  final DateTime submissionEndAt;
  final bool isDeadlinePassed;
  final int createdBy;
  final String creatorName;
  final String title;
  final String description;
  final String? prizeInfo;
  final String resolvedLanguage;
  final bool isFallback;
  final int totalEntries;
  final int scoredEntries;
  final int? winnerEntryId;
  final String? winnerName;
  final String? winnerDishTitle;
  final List<String> allowedNextStatuses;
  final List<ContestTranslationItem> translations;

  const ContestAdminModel({
    required this.id,
    required this.entryType,
    required this.status,
    required this.submissionStartAt,
    required this.submissionEndAt,
    required this.isDeadlinePassed,
    required this.createdBy,
    required this.creatorName,
    required this.title,
    required this.description,
    this.prizeInfo,
    required this.resolvedLanguage,
    required this.isFallback,
    required this.totalEntries,
    required this.scoredEntries,
    this.winnerEntryId,
    this.winnerName,
    this.winnerDishTitle,
    required this.allowedNextStatuses,
    required this.translations,
  });

  factory ContestAdminModel.fromJson(Map<String, dynamic> json) =>
      ContestAdminModel(
        id: (json['id'] as num).toInt(),
        entryType: json['entryType'] as String? ?? 'Recipe',
        status: json['status'] as String? ?? 'Upcoming',
        submissionStartAt:
            DateTime.tryParse(json['submissionStartAt'] as String? ?? '') ??
            DateTime.now(),
        submissionEndAt:
            DateTime.tryParse(json['submissionEndAt'] as String? ?? '') ??
            DateTime.now(),
        isDeadlinePassed: json['isDeadlinePassed'] as bool? ?? false,
        createdBy: (json['createdBy'] as num?)?.toInt() ?? 0,
        creatorName: json['creatorName'] as String? ?? 'Chef James Thew',
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        prizeInfo: json['prizeInfo'] as String?,
        resolvedLanguage: json['resolvedLanguage'] as String? ?? 'en',
        isFallback: json['isFallback'] as bool? ?? false,
        totalEntries: (json['totalEntries'] as num?)?.toInt() ?? 0,
        scoredEntries: (json['scoredEntries'] as num?)?.toInt() ?? 0,
        winnerEntryId: (json['winnerEntryId'] as num?)?.toInt(),
        winnerName: json['winnerName'] as String?,
        winnerDishTitle: json['winnerDishTitle'] as String?,
        allowedNextStatuses:
            (json['allowedNextStatuses'] as List<dynamic>? ?? [])
                .map((e) => e.toString())
                .toList(),
        translations: (json['translations'] as List<dynamic>? ?? [])
            .map(
              (e) => ContestTranslationItem.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList(),
      );

  ContestTranslationItem? translationFor(String langCode) => translations
      .where((t) => t.langCode.toLowerCase() == langCode.toLowerCase())
      .firstOrNull;

  bool get isAnnounced => status.toLowerCase() == 'announced';
  bool get canReviewEntries =>
      status.toLowerCase() == 'open' ||
      status.toLowerCase() == 'reviewing' ||
      isAnnounced;
}

class ContestTranslationItem {
  final String langCode;
  final String title;
  final String description;
  final String? prizeInfo;

  const ContestTranslationItem({
    required this.langCode,
    required this.title,
    required this.description,
    this.prizeInfo,
  });

  factory ContestTranslationItem.fromJson(Map<String, dynamic> json) =>
      ContestTranslationItem(
        langCode: json['langCode'] as String? ?? 'en',
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        prizeInfo: json['prizeInfo'] as String?,
      );
}

class UpsertContestPayload {
  final String entryType;
  final String status;
  final DateTime submissionStartAtUtc;
  final DateTime submissionEndAtUtc;
  final String titleEn;
  final String descriptionEn;
  final String? prizeInfoEn;
  final String? titleVi;
  final String? descriptionVi;
  final String? prizeInfoVi;

  const UpsertContestPayload({
    required this.entryType,
    required this.status,
    required this.submissionStartAtUtc,
    required this.submissionEndAtUtc,
    required this.titleEn,
    required this.descriptionEn,
    this.prizeInfoEn,
    this.titleVi,
    this.descriptionVi,
    this.prizeInfoVi,
  });

  Map<String, dynamic> toJson() => {
    'entryType': entryType,
    'status': status,
    'submissionStartAt': submissionStartAtUtc.toUtc().toIso8601String(),
    'submissionEndAt': submissionEndAtUtc.toUtc().toIso8601String(),
    'titleEn': titleEn,
    'descriptionEn': descriptionEn,
    'prizeInfoEn': prizeInfoEn,
    'titleVi': titleVi,
    'descriptionVi': descriptionVi,
    'prizeInfoVi': prizeInfoVi,
  };
}

class ContestEntryReviewModel {
  final int id;
  final int contestId;
  final int? userId;
  final bool isGuest;
  final String participantName;
  final String? participantEmail;
  final String? participantPhone;
  final String participantRoleLabel;
  final String title;
  final String? ingredientsJson;
  final String? stepsJson;
  final String? tipContent;
  final String? imageUrl;
  final int? tasteScore;
  final int? creativityScore;
  final int? presentationScore;
  final int? totalScore;
  final String? chefJudgeNotes;
  final bool isWinner;
  final DateTime submittedAt;

  const ContestEntryReviewModel({
    required this.id,
    required this.contestId,
    this.userId,
    required this.isGuest,
    required this.participantName,
    this.participantEmail,
    this.participantPhone,
    required this.participantRoleLabel,
    required this.title,
    this.ingredientsJson,
    this.stepsJson,
    this.tipContent,
    this.imageUrl,
    this.tasteScore,
    this.creativityScore,
    this.presentationScore,
    this.totalScore,
    this.chefJudgeNotes,
    required this.isWinner,
    required this.submittedAt,
  });

  factory ContestEntryReviewModel.fromJson(Map<String, dynamic> json) =>
      ContestEntryReviewModel(
        id: (json['id'] as num).toInt(),
        contestId: (json['contestId'] as num).toInt(),
        userId: (json['userId'] as num?)?.toInt(),
        isGuest: json['isGuest'] as bool? ?? (json['userId'] == null),
        participantName: json['participantName'] as String? ?? 'Participant',
        participantEmail: json['participantEmail'] as String?,
        participantPhone: json['participantPhone'] as String?,
        participantRoleLabel: json['participantRoleLabel'] as String? ?? '',
        title: json['title'] as String? ?? '',
        ingredientsJson: json['ingredientsJson'] as String?,
        stepsJson: json['stepsJson'] as String?,
        tipContent: json['tipContent'] as String?,
        imageUrl: json['imageUrl'] as String?,
        tasteScore: (json['tasteScore'] as num?)?.toInt(),
        creativityScore: (json['creativityScore'] as num?)?.toInt(),
        presentationScore: (json['presentationScore'] as num?)?.toInt(),
        totalScore: (json['totalScore'] as num?)?.toInt(),
        chefJudgeNotes: json['chefJudgeNotes'] as String?,
        isWinner: json['isWinner'] as bool? ?? false,
        submittedAt:
            DateTime.tryParse(json['submittedAt'] as String? ?? '') ??
            DateTime.now(),
      );

  List<String> get parsedIngredients => _parseStringList(ingredientsJson);
  List<String> get parsedSteps => _parseStringList(stepsJson);

  static List<String> _parseStringList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {
      return raw.split('\n').where((e) => e.trim().isNotEmpty).toList();
    }
    return [];
  }
}

class JudgeEntryPayload {
  final int tasteScore;
  final int creativityScore;
  final int presentationScore;
  final String? chefJudgeNotes;

  const JudgeEntryPayload({
    required this.tasteScore,
    required this.creativityScore,
    required this.presentationScore,
    this.chefJudgeNotes,
  });

  Map<String, dynamic> toJson() => {
    'tasteScore': tasteScore,
    'creativityScore': creativityScore,
    'presentationScore': presentationScore,
    'chefJudgeNotes': chefJudgeNotes,
  };
}

class AnnounceWinnerPayload {
  final int winnerEntryId;
  final String headlineEn;
  final String chefNotesEn;
  final String? headlineVi;
  final String? chefNotesVi;

  const AnnounceWinnerPayload({
    required this.winnerEntryId,
    required this.headlineEn,
    required this.chefNotesEn,
    this.headlineVi,
    this.chefNotesVi,
  });

  Map<String, dynamic> toJson() => {
    'winnerEntryId': winnerEntryId,
    'headlineEn': headlineEn,
    'chefNotesEn': chefNotesEn,
    'headlineVi': headlineVi,
    'chefNotesVi': chefNotesVi,
  };
}

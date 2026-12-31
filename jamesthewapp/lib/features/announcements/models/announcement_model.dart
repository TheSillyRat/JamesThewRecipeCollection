class AnnouncementModel {
  final int id;
  final int contestId;
  final String contestTitle;
  final String? contestPrize;
  final String entryType;
  final int winnerEntryId;
  final String winnerDisplayName;
  final bool isGuestWinner;
  final String winnerRoleLabel;
  final String winningDishTitle;
  final String? winningDishImageUrl;
  final int? totalScore;
  final String headline;
  final String chefNotes;
  final String resolvedLanguage;
  final bool isFallback;
  final DateTime publishedAt;

  const AnnouncementModel({
    required this.id,
    required this.contestId,
    required this.contestTitle,
    this.contestPrize,
    required this.entryType,
    required this.winnerEntryId,
    required this.winnerDisplayName,
    required this.isGuestWinner,
    required this.winnerRoleLabel,
    required this.winningDishTitle,
    this.winningDishImageUrl,
    this.totalScore,
    required this.headline,
    required this.chefNotes,
    required this.resolvedLanguage,
    required this.isFallback,
    required this.publishedAt,
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) =>
      AnnouncementModel(
        id: (json['id'] as num).toInt(),
        contestId: (json['contestId'] as num).toInt(),
        contestTitle: json['contestTitle'] as String? ?? '',
        contestPrize: json['contestPrize'] as String?,
        entryType: json['entryType'] as String? ?? 'Recipe',
        winnerEntryId: (json['winnerEntryId'] as num).toInt(),
        winnerDisplayName: json['winnerDisplayName'] as String? ?? '',
        isGuestWinner: json['isGuestWinner'] as bool? ?? false,
        winnerRoleLabel: json['winnerRoleLabel'] as String? ?? '',
        winningDishTitle: json['winningDishTitle'] as String? ?? '',
        winningDishImageUrl: json['winningDishImageUrl'] as String?,
        totalScore: (json['totalScore'] as num?)?.toInt(),
        headline: json['headline'] as String? ?? '',
        chefNotes: json['chefNotes'] as String? ?? '',
        resolvedLanguage: json['resolvedLanguage'] as String? ?? 'en',
        isFallback: json['isFallback'] as bool? ?? false,
        publishedAt:
            DateTime.tryParse(json['publishedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

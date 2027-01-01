class TipModel {
  final int id;
  final String slug;
  final int authorId;
  final String authorName;
  final String authorRole;
  final String? imageUrl;
  final bool isFree;
  final bool isLocked;
  final String status;
  final String title;
  final String summary;
  final String? content;
  final int readTimeMinutes;
  final String resolvedLanguage;
  final bool isFallback;
  final bool canEdit;
  final bool canDelete;
  final DateTime createdAt;
  final List<TipTranslationItem> translations;

  const TipModel({
    required this.id,
    required this.slug,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    this.imageUrl,
    required this.isFree,
    required this.isLocked,
    required this.status,
    required this.title,
    required this.summary,
    this.content,
    required this.readTimeMinutes,
    required this.resolvedLanguage,
    required this.isFallback,
    required this.canEdit,
    required this.canDelete,
    required this.createdAt,
    required this.translations,
  });

  factory TipModel.fromJson(Map<String, dynamic> json) => TipModel(
        id: (json['id'] as num).toInt(),
        slug: json['slug'] as String? ?? '',
        authorId: (json['authorId'] as num?)?.toInt() ?? 0,
        authorName: json['authorName'] as String? ?? '',
        authorRole: json['authorRole'] as String? ?? 'Member',
        imageUrl: json['imageUrl'] as String?,
        isFree: json['isFree'] as bool? ?? true,
        isLocked: json['isLocked'] as bool? ?? false,
        status: json['status'] as String? ?? 'Published',
        title: json['title'] as String? ?? '',
        summary: json['summary'] as String? ?? '',
        content: json['content'] as String?,
        readTimeMinutes: (json['readTimeMinutes'] as num?)?.toInt() ?? 1,
        resolvedLanguage: json['resolvedLanguage'] as String? ?? 'en',
        isFallback: json['isFallback'] as bool? ?? false,
        canEdit: json['canEdit'] as bool? ?? false,
        canDelete: json['canDelete'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        translations: (json['translations'] as List<dynamic>? ?? [])
            .map((e) => TipTranslationItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  TipTranslationItem? translationFor(String langCode) =>
      translations.where((t) => t.langCode.toLowerCase() == langCode.toLowerCase()).firstOrNull;
}

class TipTranslationItem {
  final String langCode;
  final String title;
  final String content;

  const TipTranslationItem({required this.langCode, required this.title, required this.content});

  factory TipTranslationItem.fromJson(Map<String, dynamic> json) => TipTranslationItem(
        langCode: json['langCode'] as String? ?? 'en',
        title: json['title'] as String? ?? '',
        content: json['content'] as String? ?? '',
      );
}

class UpsertTipPayload {
  final String? titleEn;
  final String? contentEn;
  final String? titleVi;
  final String? contentVi;
  final String? imageUrl;
  final bool isFree;
  final String status;

  const UpsertTipPayload({
    this.titleEn,
    this.contentEn,
    this.titleVi,
    this.contentVi,
    this.imageUrl,
    this.isFree = true,
    this.status = 'Published',
  });

  Map<String, dynamic> toJson() => {
        'titleEn': titleEn,
        'contentEn': contentEn,
        'titleVi': titleVi,
        'contentVi': contentVi,
        'imageUrl': imageUrl,
        'isFree': isFree,
        'status': status,
      };
}

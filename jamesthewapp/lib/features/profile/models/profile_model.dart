class UserProfileModel {
  final int id;
  final String fullName;
  final String email;
  final String? phone;
  final String? city;
  final String? bio;
  final String? avatarUrl;
  final String preferredLang;
  final String role;
  final bool isActive;
  final bool isActiveMember;
  final DateTime createdAt;
  final int myTipsCount;
  final int myRecipesCount;
  final SubscriptionSummaryModel? currentSubscription;
  final List<PaymentHistoryModel> paymentHistory;

  const UserProfileModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.city,
    this.bio,
    this.avatarUrl,
    required this.preferredLang,
    required this.role,
    required this.isActive,
    required this.isActiveMember,
    required this.createdAt,
    required this.myTipsCount,
    required this.myRecipesCount,
    this.currentSubscription,
    required this.paymentHistory,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) => UserProfileModel(
        id: (json['id'] as num).toInt(),
        fullName: json['fullName'] as String? ?? '',
        email: json['email'] as String? ?? '',
        phone: json['phone'] as String?,
        city: json['city'] as String?,
        bio: json['bio'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        preferredLang: json['preferredLang'] as String? ?? 'en',
        role: json['role'] as String? ?? 'Member',
        isActive: json['isActive'] as bool? ?? true,
        isActiveMember: json['isActiveMember'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        myTipsCount: (json['myTipsCount'] as num?)?.toInt() ?? 0,
        myRecipesCount: (json['myRecipesCount'] as num?)?.toInt() ?? 0,
        currentSubscription: json['currentSubscription'] != null
            ? SubscriptionSummaryModel.fromJson(Map<String, dynamic>.from(json['currentSubscription'] as Map))
            : null,
        paymentHistory: (json['paymentHistory'] as List<dynamic>? ?? [])
            .map((e) => PaymentHistoryModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class SubscriptionSummaryModel {
  final int id;
  final String planCode;
  final String planName;
  final double priceUsd;
  final String status;
  final DateTime startDate;
  final DateTime endDate;
  final bool isExpired;

  const SubscriptionSummaryModel({
    required this.id,
    required this.planCode,
    required this.planName,
    required this.priceUsd,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.isExpired,
  });

  factory SubscriptionSummaryModel.fromJson(Map<String, dynamic> json) => SubscriptionSummaryModel(
        id: (json['id'] as num).toInt(),
        planCode: json['planCode'] as String? ?? '',
        planName: json['planName'] as String? ?? '',
        priceUsd: (json['priceUsd'] as num?)?.toDouble() ?? 0,
        status: json['status'] as String? ?? '',
        startDate: DateTime.tryParse(json['startDate'] as String? ?? '') ?? DateTime.now(),
        endDate: DateTime.tryParse(json['endDate'] as String? ?? '') ?? DateTime.now(),
        isExpired: json['isExpired'] as bool? ?? false,
      );
}

class PaymentHistoryModel {
  final int id;
  final String receiptCode;
  final String method;
  final double amountUsd;
  final double? amountVnd;
  final String? cardBrand;
  final String? cardLast4;
  final String status;
  final DateTime createdAt;

  const PaymentHistoryModel({
    required this.id,
    required this.receiptCode,
    required this.method,
    required this.amountUsd,
    this.amountVnd,
    this.cardBrand,
    this.cardLast4,
    required this.status,
    required this.createdAt,
  });

  factory PaymentHistoryModel.fromJson(Map<String, dynamic> json) => PaymentHistoryModel(
        id: (json['id'] as num).toInt(),
        receiptCode: json['receiptCode'] as String? ?? '',
        method: json['method'] as String? ?? '',
        amountUsd: (json['amountUsd'] as num?)?.toDouble() ?? 0,
        amountVnd: (json['amountVnd'] as num?)?.toDouble(),
        cardBrand: json['cardBrand'] as String?,
        cardLast4: json['cardLast4'] as String?,
        status: json['status'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class UpdateProfilePayload {
  final String fullName;
  final String? phone;
  final String? city;
  final String? bio;
  final String? avatarUrl;
  final String preferredLang;

  const UpdateProfilePayload({
    required this.fullName,
    this.phone,
    this.city,
    this.bio,
    this.avatarUrl,
    required this.preferredLang,
  });

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'phone': phone,
        'city': city,
        'bio': bio,
        'avatarUrl': avatarUrl,
        'preferredLang': preferredLang,
      };
}

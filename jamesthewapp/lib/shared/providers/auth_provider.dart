import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/network/base_client.dart';
import '../../features/subscription/models/subscription_models.dart';

class AuthUser {
  final int id;
  final String fullName;
  final String email;
  final String role;
  final String? avatarUrl;
  final String preferredLang;
  final bool isActiveMember;
  final String label;
  final String? subscriptionPlan;
  final DateTime? subscriptionExpiresAt;

  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.avatarUrl,
    required this.preferredLang,
    required this.isActiveMember,
    required this.label,
    this.subscriptionPlan,
    this.subscriptionExpiresAt,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: (json['id'] as num).toInt(),
    fullName: json['fullName'] as String? ?? '',
    email: json['email'] as String? ?? '',
    role: json['role'] as String? ?? 'Member',
    avatarUrl: json['avatarUrl'] as String?,
    preferredLang: json['preferredLang'] as String? ?? 'en',
    isActiveMember: json['isActiveMember'] as bool? ?? false,
    label: json['label'] as String? ?? '',
    subscriptionPlan: json['subscriptionPlan'] as String?,
    subscriptionExpiresAt: json['subscriptionExpiresAt'] != null
        ? DateTime.parse(json['subscriptionExpiresAt'] as String)
        : null,
  );

  AuthUser copyWith({
    String? fullName,
    String? email,
    String? role,
    String? avatarUrl,
    String? preferredLang,
    bool? isActiveMember,
    String? subscriptionPlan,
    DateTime? subscriptionExpiresAt,
  }) => AuthUser(
    id: id,
    fullName: fullName ?? this.fullName,
    email: email ?? this.email,
    role: role ?? this.role,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    preferredLang: preferredLang ?? this.preferredLang,
    isActiveMember: isActiveMember ?? this.isActiveMember,
    label: label,
    subscriptionPlan: subscriptionPlan ?? this.subscriptionPlan,
    subscriptionExpiresAt: subscriptionExpiresAt ?? this.subscriptionExpiresAt,
  );
}

class AuthProvider extends ChangeNotifier {
  static const _devUserPrefKey = 'jt_dev_user_id';
  static const _billingHistoryKey = 'jt_billing_history';

  BaseClient? _client;
  AuthUser? _currentUser;
  List<AuthUser> _devPersonas = [];
  List<PaymentTransaction> _billingHistory = [];
  bool _isLoadingPersonas = false;
  String? _error;

  void attachClient(BaseClient client) => _client = client;

  AuthUser? get currentUser => _currentUser;
  List<AuthUser> get devPersonas => List.unmodifiable(_devPersonas);
  List<PaymentTransaction> get billingHistory =>
      List.unmodifiable(_billingHistory);
  bool get isLoadingPersonas => _isLoadingPersonas;
  String? get error => _error;

  int? get currentUserId => _currentUser?.id;
  bool get isGuest => _currentUser == null;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.role.toLowerCase() == 'admin';
  bool get isMember => isAuthenticated && !isAdmin;

  bool get hasPremiumAccess {
    if (_currentUser == null) return false;
    if (_currentUser!.subscriptionExpiresAt != null) {
      return DateTime.now().isBefore(_currentUser!.subscriptionExpiresAt!);
    }
    return _currentUser!.isActiveMember;
  }

  bool get isExpiredMember => isMember && !hasPremiumAccess;

  String get shortRoleBadge {
    if (isGuest) return 'GUEST';
    if (isAdmin) return 'ADMIN';
    return hasPremiumAccess ? 'MEMBER' : 'EXPIRED';
  }

  Future<void> init() async {
    if (_client == null) return;
    _isLoadingPersonas = true;
    _error = null;
    notifyListeners();

    try {
      final raw = await _client!.get('/dev-auth/personas');
      if (raw is List) {
        _devPersonas = raw
            .map((e) => AuthUser.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }

      final savedId = await _readSavedUserId();
      if (savedId != null && savedId > 0) {
        final match = _devPersonas.where((u) => u.id == savedId);
        _currentUser = match.isNotEmpty ? match.first : null;
      } else {
        _currentUser = null;
      }

      _billingHistory = await _readBillingHistory();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoadingPersonas = false;
      notifyListeners();
    }
  }

  Future<void> switchToGuest() async {
    _currentUser = null;
    notifyListeners();
    await _saveUserId(0);
  }

  Future<void> switchToUser(AuthUser user) async {
    _currentUser = user;
    notifyListeners();
    await _saveUserId(user.id);
  }

  Future<void> switchToAdmin() async {
    final admins = _devPersonas.where((u) => u.role.toLowerCase() == 'admin');
    if (admins.isNotEmpty) await switchToUser(admins.first);
  }

  void syncProfileUpdate({
    required String fullName,
    String? avatarUrl,
    required String preferredLang,
  }) {
    if (_currentUser == null) return;
    final updated = _currentUser!.copyWith(
      fullName: fullName,
      avatarUrl: avatarUrl,
      preferredLang: preferredLang,
    );
    _currentUser = updated;
    _devPersonas = _devPersonas
        .map((u) => u.id == updated.id ? updated : u)
        .toList();
    notifyListeners();
  }

  Future<int?> _readSavedUserId() async {
    try {
      return (await SharedPreferences.getInstance()).getInt(_devUserPrefKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveUserId(int id) async {
    try {
      await (await SharedPreferences.getInstance()).setInt(_devUserPrefKey, id);
    } catch (_) {}
  }

  Future<List<PaymentTransaction>> _readBillingHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString(_billingHistoryKey);
      if (jsonStr == null) return [];
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      return jsonList
          .map((e) => PaymentTransaction.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveBillingHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _billingHistory.map((e) => e.toJson()).toList();
      await prefs.setString(_billingHistoryKey, jsonEncode(jsonList));
    } catch (_) {}
  }

  Future<void> refreshCurrentUser() async {
    if (_client == null || _currentUser == null) return;
    try {
      final raw = await _client!.get('/dev-auth/personas');
      if (raw is List) {
        _devPersonas = raw
            .map((e) => AuthUser.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

        final match = _devPersonas.where((u) => u.id == _currentUser!.id);
        if (match.isNotEmpty) {
          _currentUser = match.first;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint("Failed to refresh user: $e");
    }
  }

  Future<void> activateMembership({
    required SubscriptionPlan plan,
    required PaymentTransaction transaction,
    String? fullName,
    String? email,
  }) async {
    if (isGuest) {
      // Find a member persona to use as a base or create a mock member
      final members = _devPersonas
          .where((u) => u.role.toLowerCase() == 'member')
          .toList();
      if (members.isNotEmpty) {
        _currentUser = members.first.copyWith(
          fullName: fullName ?? members.first.fullName,
          email: email ?? members.first.email,
          isActiveMember: true,
          subscriptionPlan: plan.name,
          subscriptionExpiresAt: transaction.validUntil,
        );
      } else {
        _currentUser = AuthUser(
          id: 999, // dummy new user id
          fullName: fullName ?? 'New Member',
          email: email ?? 'member@example.com',
          role: 'Member',
          preferredLang: 'en',
          isActiveMember: true,
          label: 'New Member',
          subscriptionPlan: plan.name,
          subscriptionExpiresAt: transaction.validUntil,
        );
      }
      await _saveUserId(_currentUser!.id);
    } else {
      _currentUser = _currentUser!.copyWith(
        isActiveMember: true,
        subscriptionPlan: plan.name,
        subscriptionExpiresAt: transaction.validUntil,
      );
      if (_devPersonas.any((u) => u.id == _currentUser!.id)) {
        _devPersonas = _devPersonas
            .map((u) => u.id == _currentUser!.id ? _currentUser! : u)
            .toList();
      }
    }

    _billingHistory.insert(0, transaction);
    await _saveBillingHistory();
    notifyListeners();
  }
}

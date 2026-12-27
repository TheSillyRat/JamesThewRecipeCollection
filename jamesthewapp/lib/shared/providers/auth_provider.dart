import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/base_client.dart';

class AuthUser {
  final int id;
  final String fullName;
  final String email;
  final String role;
  final String? avatarUrl;
  final String preferredLang;
  final bool isActiveMember;
  final String label;

  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.avatarUrl,
    required this.preferredLang,
    required this.isActiveMember,
    required this.label,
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
      );

  AuthUser copyWith({
    String? fullName,
    String? avatarUrl,
    String? preferredLang,
    bool? isActiveMember,
  }) =>
      AuthUser(
        id: id,
        fullName: fullName ?? this.fullName,
        email: email,
        role: role,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        preferredLang: preferredLang ?? this.preferredLang,
        isActiveMember: isActiveMember ?? this.isActiveMember,
        label: label,
      );
}

class AuthProvider extends ChangeNotifier {
  static const _devUserPrefKey = 'jt_dev_user_id';

  BaseClient? _client;
  AuthUser? _currentUser;
  List<AuthUser> _devPersonas = [];
  bool _isLoadingPersonas = false;
  String? _error;

  void attachClient(BaseClient client) => _client = client;

  AuthUser? get currentUser => _currentUser;
  List<AuthUser> get devPersonas => List.unmodifiable(_devPersonas);
  bool get isLoadingPersonas => _isLoadingPersonas;
  String? get error => _error;

  int? get currentUserId => _currentUser?.id;
  bool get isGuest => _currentUser == null;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.role.toLowerCase() == 'admin';
  bool get isMember => isAuthenticated && !isAdmin;
  bool get hasPremiumAccess => _currentUser?.isActiveMember ?? false;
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
    _devPersonas = _devPersonas.map((u) => u.id == updated.id ? updated : u).toList();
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
}

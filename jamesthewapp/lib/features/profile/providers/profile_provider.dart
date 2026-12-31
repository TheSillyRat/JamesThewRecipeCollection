import 'package:flutter/material.dart';

import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../models/profile_model.dart';
import '../services/profile_service.dart';

class ProfileProvider extends ChangeNotifier {
  final ProfileApiService _service;
  final AuthProvider _auth;
  final LocaleProvider _locale;

  ProfileProvider(this._service, this._auth, this._locale);

  UserProfileModel? _profile;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;

  UserProfileModel? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  Future<void> loadProfile() async {
    if (_auth.isGuest) {
      _profile = null;
      _error = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _profile = await _service.getMyProfile();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserProfileModel> saveProfile(UpdateProfilePayload payload) async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final updated = await _service.updateMyProfile(payload);
      _profile = updated;
      _auth.syncProfileUpdate(
        fullName: updated.fullName,
        avatarUrl: updated.avatarUrl,
        preferredLang: updated.preferredLang,
      );
      await _locale.setLanguage(updated.preferredLang);
      return updated;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

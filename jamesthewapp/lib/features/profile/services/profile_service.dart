import '../../../services/network/base_client.dart';
import '../models/profile_model.dart';

class ProfileApiService {
  final BaseClient _client;
  ProfileApiService(this._client);

  Future<UserProfileModel> getMyProfile() async {
    final raw = await _client.get('/profile');
    return UserProfileModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<UserProfileModel> updateMyProfile(UpdateProfilePayload payload) async {
    final raw = await _client.put('/profile', data: payload.toJson());
    return UserProfileModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }
}

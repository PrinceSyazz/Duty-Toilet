import 'package:flutter/foundation.dart';

import '../data/profile_repository.dart';
import '../models/profile.dart';

class ProfileStore extends ChangeNotifier {
  ProfileStore({required ProfileRepository repository})
    : _repository = repository;

  final ProfileRepository _repository;
  List<Profile> _profiles = [];
  Profile? _activeProfile;

  List<Profile> get profiles => List.unmodifiable(_profiles);
  Profile? get activeProfile => _activeProfile;

  Future<void> initialize() async {
    _profiles = await _repository.getProfiles();
    final activeId = await _repository.getActiveProfileId();
    _activeProfile = _profiles.cast<Profile?>().firstWhere(
      (profile) => profile?.id == activeId,
      orElse: () => null,
    );
    if (_activeProfile == null && activeId != null) {
      await _repository.setActiveProfileId(null);
    }
    notifyListeners();
  }

  Future<Profile> createProfile({
    required String name,
    required String avatar,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Profile name cannot be empty.');
    }

    final profile = await _repository.createProfile(
      name: trimmedName,
      avatar: avatar,
    );
    await _repository.setActiveProfileId(profile.id);
    _profiles = [..._profiles, profile];
    _activeProfile = profile;
    notifyListeners();
    return profile;
  }

  Future<void> selectProfile(int id) async {
    Profile? profile;
    for (final item in _profiles) {
      if (item.id == id) {
        profile = item;
        break;
      }
    }
    if (profile == null) {
      throw StateError('No profile exists with id "$id".');
    }
    await _repository.setActiveProfileId(id);
    _activeProfile = profile;
    notifyListeners();
  }

  void showProfileSelection() {
    _activeProfile = null;
    notifyListeners();
  }

  Future<void> deleteProfile(int id) async {
    await _repository.deleteProfile(id);
    _profiles = _profiles.where((profile) => profile.id != id).toList();
    if (_activeProfile?.id == id) {
      _activeProfile = null;
    }
    notifyListeners();
  }
}

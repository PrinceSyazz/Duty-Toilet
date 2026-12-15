import 'package:flutter/foundation.dart';

import '../models/profile.dart';

class ProfileStore extends ChangeNotifier {
  final List<Profile> _profiles = [];
  Profile? _activeProfile;

  List<Profile> get profiles => List.unmodifiable(_profiles);
  Profile? get activeProfile => _activeProfile;

  Profile createProfile({required String name, required String avatar}) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Profile name cannot be empty.');
    }

    final createdAt = DateTime.now();
    final profile = Profile(
      id: createdAt.microsecondsSinceEpoch.toString(),
      name: trimmedName,
      avatar: avatar,
      createdAt: createdAt,
    );

    _profiles.add(profile);
    _activeProfile = profile;
    notifyListeners();
    return profile;
  }

  void selectProfile(String id) {
    for (final profile in _profiles) {
      if (profile.id == id) {
        _activeProfile = profile;
        notifyListeners();
        return;
      }
    }
    throw StateError('No profile exists with id "$id".');
  }

  void showProfileSelection() {
    _activeProfile = null;
    notifyListeners();
  }
}

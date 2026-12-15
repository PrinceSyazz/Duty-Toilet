import 'package:duty/data/profile_repository.dart';
import 'package:duty/models/profile.dart';
import 'package:duty/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('creates a profile and opens the Home screen', (tester) async {
    await tester.pumpWidget(
      DutyApp(profileRepository: _MemoryProfileRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('A little time for you.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile-name-field')), 'Alex');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Ready when you are.'), findsOneWidget);
    expect(find.text('Alex'), findsOneWidget);
  });

  testWidgets('bottom navigation and home swipe stay in sync', (tester) async {
    await tester.pumpWidget(
      DutyApp(profileRepository: _MemoryProfileRepository()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-name-field')), 'Alex');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-history')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet!'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-home')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('home-swipe-surface')),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fun Facts'), findsWidgets);
    expect(find.textContaining('Garu kaki kiri'), findsOneWidget);
  });

  testWidgets('existing profiles can be switched and deleted', (tester) async {
    final repository = _MemoryProfileRepository();
    await repository.createProfile(name: 'Sam', avatar: '🐻');
    await repository.setActiveProfileId(1);
    await tester.pumpWidget(DutyApp(profileRepository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete this profile'));
    await tester.pumpAndSettle();
    expect(find.textContaining('all sessions saved'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsWidgets);

    await tester.tap(find.text('Delete this profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete profile'));
    await tester.pumpAndSettle();

    expect(find.text('A little time for you.'), findsOneWidget);
  });
}

class _MemoryProfileRepository implements ProfileRepository {
  final List<Profile> _profiles = [];
  int? _activeId;
  int _nextId = 1;

  @override
  Future<List<Profile>> getProfiles() async => List.of(_profiles);

  @override
  Future<int?> getActiveProfileId() async => _activeId;

  @override
  Future<Profile> createProfile({
    required String name,
    required String avatar,
  }) async {
    final profile = Profile(
      id: _nextId++,
      name: name,
      avatar: avatar,
      createdAt: DateTime.now(),
    );
    _profiles.add(profile);
    return profile;
  }

  @override
  Future<void> setActiveProfileId(int? id) async {
    _activeId = id;
  }

  @override
  Future<void> deleteProfile(int id) async {
    _profiles.removeWhere((profile) => profile.id == id);
    if (_activeId == id) {
      _activeId = null;
    }
  }
}

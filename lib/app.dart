import 'package:flutter/material.dart';

import 'screens/duty_shell.dart';
import 'screens/profile_selection_screen.dart';
import 'state/profile_store.dart';
import 'theme/app_theme.dart';

class DutyApp extends StatefulWidget {
  const DutyApp({super.key});

  @override
  State<DutyApp> createState() => _DutyAppState();
}

class _DutyAppState extends State<DutyApp> {
  final ProfileStore _profileStore = ProfileStore();

  @override
  void dispose() {
    _profileStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DUTY',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AnimatedBuilder(
        animation: _profileStore,
        builder: (context, _) {
          final activeProfile = _profileStore.activeProfile;
          if (activeProfile == null) {
            return ProfileSelectionScreen(profileStore: _profileStore);
          }
          return DutyShell(profileStore: _profileStore, profile: activeProfile);
        },
      ),
    );
  }
}

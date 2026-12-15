import 'package:flutter/material.dart';

import '../state/profile_store.dart';
import '../theme/app_theme.dart';
import '../widgets/duty_card.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/screen_heading.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.profileStore, super.key});

  final ProfileStore profileStore;

  @override
  Widget build(BuildContext context) {
    final profile = profileStore.activeProfile!;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeading(
                eyebrow: 'Your space',
                title: 'Profile & settings',
                description: 'Keep things comfy and make DUTY yours.',
              ),
              const SizedBox(height: 22),
              DutyCard(
                child: Row(
                  children: [
                    ProfileAvatar(avatar: profile.avatar, size: 60),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Active profile',
                            style: TextStyle(color: DutyColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SettingRow(
                icon: Icons.swap_horiz_rounded,
                title: 'Switch or add a profile',
                subtitle: 'Keep each person’s sessions separate.',
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: profileStore.showProfileSelection,
              ),
              const SizedBox(height: 12),
              _SettingRow(
                icon: Icons.delete_outline_rounded,
                title: 'Delete this profile',
                subtitle: 'Remove this profile and its local data.',
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: DutyColors.orange,
                ),
                onTap: () => _confirmDeleteProfile(context, profile.id),
              ),
              const SizedBox(height: 12),
              const DutyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Floating timer',
                      style: TextStyle(
                        color: DutyColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Android overlay controls arrive in Phase 6.',
                      style: TextStyle(
                        color: DutyColors.muted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'ABOUT DUTY',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: DutyColors.orange,
                  fontSize: 11,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              const DutyCard(
                child: Row(
                  children: [
                    Icon(Icons.wc_rounded, color: DutyColors.orange, size: 26),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'DUTY is your playful, private bathroom-time '
                        'companion. Version 1.0.0',
                        style: TextStyle(color: DutyColors.ink, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteProfile(
    BuildContext context,
    int profileId,
  ) async {
    final profileName = profileStore.activeProfile?.name ?? 'this profile';
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete profile?'),
        content: Text(
          'Delete $profileName and all sessions saved for this profile? '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: DutyColors.brown,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete profile'),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !context.mounted) {
      return;
    }
    try {
      await profileStore.deleteProfile(profileId);
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete this profile: $error')),
      );
    }
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DutyColors.paper,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(icon, color: DutyColors.orange, size: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

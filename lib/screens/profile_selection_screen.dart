import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../state/profile_store.dart';
import '../theme/app_theme.dart';
import '../widgets/duty_button.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/screen_heading.dart';

class ProfileSelectionScreen extends StatefulWidget {
  const ProfileSelectionScreen({required this.profileStore, super.key});

  final ProfileStore profileStore;

  @override
  State<ProfileSelectionScreen> createState() => _ProfileSelectionScreenState();
}

class _ProfileSelectionScreenState extends State<ProfileSelectionScreen> {
  static const _avatars = ['🐻', '🐸', '🐱', '🐼', '🦊', '🐰'];

  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _selectedAvatar = _avatars.first;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    try {
      await widget.profileStore.createProfile(
        name: _nameController.text,
        avatar: _selectedAvatar,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save this profile: $error')),
      );
    }
  }

  Future<void> _selectProfile(int id) async {
    try {
      await widget.profileStore.selectProfile(id);
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not switch profiles: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profiles = widget.profileStore.profiles;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _BrandLockup(),
                  const SizedBox(height: 38),
                  const ScreenHeading(
                    eyebrow: 'Welcome to DUTY',
                    title: 'A little time for you.',
                    description:
                        'Make a local profile to keep your bathroom breaks '
                        'organized. No account, no awkward questions.',
                  ),
                  const SizedBox(height: 28),
                  if (profiles.isNotEmpty) ...[
                    Text(
                      'Choose your profile',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    ...profiles.map(
                      (profile) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ProfileOption(
                          profile: profile,
                          onTap: () => _selectProfile(profile.id),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Or make a new one',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    const SizedBox(height: 24),
                  ],
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profiles.isEmpty
                              ? 'Choose your little sidekick'
                              : 'Pick an avatar',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: _avatars.map((avatar) {
                            final selected = avatar == _selectedAvatar;
                            return Semantics(
                              button: true,
                              selected: selected,
                              label: 'Avatar $avatar',
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _selectedAvatar = avatar),
                                borderRadius: BorderRadius.circular(24),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 52,
                                  height: 52,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? DutyColors.sunshine
                                        : DutyColors.paper,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: selected
                                          ? DutyColors.orange
                                          : DutyColors.line,
                                      width: selected ? 2 : 1,
                                    ),
                                  ),
                                  child: Text(
                                    avatar,
                                    style: const TextStyle(fontSize: 25),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 22),
                        TextFormField(
                          key: const Key('profile-name-field'),
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          maxLength: 24,
                          decoration: const InputDecoration(
                            labelText: 'Your name',
                            hintText: 'e.g. Alex',
                            counterText: '',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Add a name to continue.';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) => _createProfile(),
                        ),
                        const SizedBox(height: 18),
                        DutyButton(
                          label: 'Continue',
                          icon: Icons.waving_hand_rounded,
                          onPressed: _createProfile,
                        ),
                        const SizedBox(height: 14),
                        const Center(
                          child: Text(
                            'No account or cloud. Your profiles stay on '
                            'this device.',
                            style: TextStyle(
                              color: DutyColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileOption extends StatelessWidget {
  const _ProfileOption({required this.profile, required this.onTap});

  final Profile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DutyColors.paper,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: DutyColors.line),
          ),
          child: Row(
            children: [
              ProfileAvatar(avatar: profile.avatar, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  profile.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: DutyColors.orange),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: DutyColors.sunshine,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.wc_rounded,
            color: DutyColors.brown,
            size: 27,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DUTY',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.8,
              ),
            ),
            const Text(
              'A throne-time companion',
              style: TextStyle(color: DutyColors.muted, fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }
}

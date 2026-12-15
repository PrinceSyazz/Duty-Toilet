import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({required this.avatar, this.size = 52, super.key});

  final String avatar;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: DutyColors.sunshine.withValues(alpha: 0.42),
        shape: BoxShape.circle,
        border: Border.all(color: DutyColors.paper, width: 3),
      ),
      child: Text(avatar, style: TextStyle(fontSize: size * 0.48)),
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class DutyCard extends StatelessWidget {
  const DutyCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = DutyColors.paper,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: DutyColors.line.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: DutyColors.brown.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }
}

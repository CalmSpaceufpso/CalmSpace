import 'package:flutter/material.dart';

import '../theme/calm_theme.dart';

/// Bolita roja con lo que hay sin leer, sola o sobre [child]. Con cero no se ve.
class CalmBadge extends StatelessWidget {
  const CalmBadge({super.key, required this.count, this.child});

  final int count;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: CalmColors.coral,
      textColor: Colors.white,
      largeSize: 18,
      label: Text(count > 99 ? '99+' : '$count'),
      child: child,
    );
  }
}

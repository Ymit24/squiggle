import 'package:flutter/material.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';

/// Returns a group of brush settings to their defaults.
class BrushFieldResetButton extends StatelessWidget {
  const BrushFieldResetButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 22,
    child: IconButton(
      tooltip: 'Clear brush override',
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      alignment: Alignment.centerLeft,
      color: context.squiggleTheme.colors.subtext0,
      icon: const Icon(Icons.restart_alt, size: 16),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/inspector/widgets/metrics.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/widgets/squiggle_tooltip.dart';

/// One color of a palette. The active color is ringed, with a gap between the
/// two so the ring stays visible around white and black alike.
class StyleColorSwatch extends StatefulWidget {
  const StyleColorSwatch({
    super.key,
    required this.color,
    required this.tooltip,
    this.tooltipDetail,
    required this.isActive,
    required this.onPressed,
    this.shape = BoxShape.rectangle,
  });

  /// The color to pick, or null for no color.
  final Color? color;

  /// Name of the color, shown on hover and used as its accessible label.
  final String tooltip;

  /// Subdued extra detail in the tooltip, such as a hex value.
  final String? tooltipDetail;
  final bool isActive;
  final VoidCallback onPressed;
  final BoxShape shape;

  @override
  State<StyleColorSwatch> createState() => _StyleColorSwatchState();
}

class _StyleColorSwatchState extends State<StyleColorSwatch> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.isActive,
    label: widget.tooltip,
    child: SquiggleTooltip(
      label: widget.tooltip,
      detail: widget.tooltipDetail,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onPressed,
          behavior: HitTestBehavior.opaque,
          child: _buildSwatch(context.squiggleTheme),
        ),
      ),
    ),
  );

  Widget _buildSwatch(SquiggleTheme theme) {
    final colors = theme.colors;
    return AnimatedContainer(
      duration: inspectorMotion,
      width: theme.spacing.swatchSize,
      height: theme.spacing.swatchSize,
      decoration: BoxDecoration(
        color: widget.color ?? colors.surface0,
        shape: widget.shape,
        borderRadius: widget.shape == BoxShape.circle
            ? null
            : BorderRadius.circular(theme.radii.swatch),
        border: Border.all(
          color: colors.text.withValues(alpha: _hovering ? 0.7 : 0.15),
          width: theme.spacing.swatchBorderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.text.withValues(alpha: widget.isActive ? 1 : 0),
            spreadRadius: widget.isActive ? 3 : 0,
          ),
          BoxShadow(
            color: colors.mantle.withValues(alpha: widget.isActive ? 1 : 0),
            spreadRadius: widget.isActive ? 1.5 : 0,
          ),
        ],
      ),
      child: widget.color == null
          ? CustomPaint(painter: _NoneSwatchPainter(color: colors.subtext0))
          : null,
    );
  }
}

class _NoneSwatchPainter extends CustomPainter {
  const _NoneSwatchPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawLine(
    Offset(size.width * 0.75, size.height * 0.25),
    Offset(size.width * 0.25, size.height * 0.75),
    Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round,
  );

  @override
  bool shouldRepaint(covariant _NoneSwatchPainter oldDelegate) =>
      oldDelegate.color != color;
}

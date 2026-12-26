import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:squiggle_flutter/collab/collab_session.dart';
import 'package:squiggle_flutter/collab/participant.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';

/// Paints other people's selections and pointers over the canvas, in their own
/// color and labelled with their name. Screen-sized at every zoom level.
class PresencePainter extends CustomPainter {
  PresencePainter({
    required this.context,
    required this.session,
    required this.cursors,
  }) : super(repaint: Listenable.merge([context, session, cursors]));

  final EditorContext context;
  final CollabSession? session;

  /// Eased world position of each participant's pointer.
  final ValueListenable<Map<int, Offset>> cursors;

  @override
  void paint(Canvas canvas, Size size) {
    final participants = session?.participants.values ?? const [];
    for (final participant in participants) {
      _paintSelection(canvas, participant);
    }
    // Pointers go on top of everyone's selections.
    for (final participant in participants) {
      if (cursors.value[participant.id] case final world?) {
        _paintCursor(canvas, context.camera.worldToScreen(world), participant);
      }
    }
  }

  @override
  bool shouldRepaint(PresencePainter oldDelegate) => true;

  void _paintSelection(Canvas canvas, Participant participant) {
    final outline = Paint()
      ..color = participant.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final id in participant.selection) {
      if (!context.document.contains(id)) continue;
      final frame = context.document.frameOf(id);
      final rect = context.camera.worldToScreenBounds(frame.rect).inflate(8);
      canvas
        ..save()
        ..translate(rect.center.dx, rect.center.dy)
        ..rotate(frame.rotation)
        ..translate(-rect.center.dx, -rect.center.dy)
        ..drawRect(rect, outline);
      _paintName(canvas, rect.topLeft - const Offset(1, 19), participant);
      canvas.restore();
    }
  }

  void _paintCursor(Canvas canvas, Offset tip, Participant participant) {
    final arrow = Path()
      ..moveTo(0, 0)
      ..lineTo(0, 17)
      ..lineTo(4.5, 13)
      ..lineTo(7.5, 19.5)
      ..lineTo(10.5, 18)
      ..lineTo(7.5, 12)
      ..lineTo(13, 12)
      ..close();
    final placed = arrow.shift(tip);
    canvas
      ..drawPath(placed, Paint()..color = participant.color)
      ..drawPath(
        placed,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    _paintName(canvas, tip + const Offset(12, 20), participant);
  }

  void _paintName(Canvas canvas, Offset topLeft, Participant participant) {
    final text = TextPainter(
      text: TextSpan(
        text: participant.name,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final chip = topLeft & Size(text.width + 10, text.height + 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(chip, const Radius.circular(4)),
      Paint()..color = participant.color,
    );
    text
      ..paint(canvas, topLeft + const Offset(5, 2))
      ..dispose();
  }
}

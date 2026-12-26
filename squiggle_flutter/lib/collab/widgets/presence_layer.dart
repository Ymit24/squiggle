import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/collab/collab.dart';
import 'package:squiggle_flutter/collab/collab_session.dart';
import 'package:squiggle_flutter/collab/participant.dart';
import 'package:squiggle_flutter/collab/presence_painter.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';

/// Wraps the canvas in a shared session: reports where this pointer is and
/// draws where everyone else's is, easing between the positions received.
class PresenceLayer extends StatefulWidget {
  const PresenceLayer({
    super.key,
    required this.editorContext,
    required this.child,
  });

  final EditorContext editorContext;
  final Widget child;

  @override
  State<PresenceLayer> createState() => _PresenceLayerState();
}

class _PresenceLayerState extends State<PresenceLayer>
    with SingleTickerProviderStateMixin {
  /// How long a pointer takes to cover most of the way to its new position.
  static const _easing = Duration(milliseconds: 50);

  late final Ticker _ticker;
  final _cursors = ValueNotifier<Map<int, Offset>>(const {});
  CollabSession? _session;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = Provider.of<Collab?>(context)?.session;
    if (session == _session) return;
    _session?.removeListener(_animate);
    _session = session?..addListener(_animate);
    _cursors.value = const {};
  }

  @override
  void dispose() {
    _session?.removeListener(_animate);
    _ticker.dispose();
    _cursors.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onExit: (_) => _session?.moveCursor(null),
      child: Listener(
        onPointerHover: _onPointer,
        onPointerDown: _onPointer,
        onPointerMove: _onPointer,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            IgnorePointer(
              child: ClipRect(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: PresencePainter(
                      context: widget.editorContext,
                      session: _session,
                      cursors: _cursors,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onPointer(PointerEvent event) => _session?.moveCursor(
    widget.editorContext.camera.screenToWorld(event.localPosition),
  );

  void _animate() {
    if (_ticker.isActive) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  /// Moves each pointer toward its latest position, stopping once all arrive.
  void _tick(Duration elapsed) {
    final step = (elapsed - _lastTick).inMicroseconds / _easing.inMicroseconds;
    final fraction = 1 - math.exp(-step);
    _lastTick = elapsed;
    final arrived = widget.editorContext.camera.screenLengthToWorldLength(0.5);

    var moving = false;
    final next = <int, Offset>{};
    for (final participant
        in _session?.participants.values ?? const <Participant>[]) {
      final target = participant.cursor;
      if (target == null) continue;
      final from = _cursors.value[participant.id] ?? target;
      final to = Offset.lerp(from, target, fraction)!;
      final done = (target - to).distance <= arrived;
      next[participant.id] = done ? target : to;
      moving = moving || !done;
    }
    _cursors.value = next;
    if (!moving) _ticker.stop();
  }
}

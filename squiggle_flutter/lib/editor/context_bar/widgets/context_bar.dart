import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_layout.dart';
import 'package:squiggle_flutter/editor/context_bar/context_bar_tab.dart';
import 'package:squiggle_flutter/editor/context_bar/widgets/context_bar_panel.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/editor/widgets/pointer_claims.dart';
import 'package:squiggle_flutter/models/node_id.dart';

typedef _Place = ({
  Set<NodeId> nodes,
  (Offset, double, Size) view,
  ContextBarLayout layout,
});

/// Style and layout settings floating next to the selection.
///
/// It follows the selection through pan and zoom, and steps aside during
/// canvas gestures and text editing. Like the inline text editor it claims its
/// own presses, while scrolling over it still reaches the canvas. While the
/// pointer is on it, it holds its place when its own controls move or resize
/// the selection, so the next click lands where the last one did.
class ContextBar extends StatefulWidget {
  const ContextBar({
    super.key,
    required this.editorContext,
    required this.pointerClaims,
  });

  final EditorContext editorContext;
  final PointerClaims pointerClaims;

  @override
  State<ContextBar> createState() => _ContextBarState();
}

class _ContextBarState extends State<ContextBar> {
  /// Kept while the bar is hidden, so it reopens on the tab last used.
  final _tab = ValueNotifier(ContextBarTab.stroke);

  bool _isHovered = false;
  _Place? _place;

  EditorContext get _editor => widget.editorContext;

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _editor,
    builder: (context, panel) {
      _place = _findPlace();
      if (_place case final place?) {
        return CustomSingleChildLayout(delegate: place.layout, child: panel);
      }
      // A removed widget gets no exit event.
      _isHovered = false;
      return const SizedBox.shrink();
    },
    // Built once per appearance: panning only moves it.
    child: _buildPanel(context),
  );

  Widget _buildPanel(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 120),
    curve: Curves.easeOut,
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, child: child),
    child: MouseRegion(
      onEnter: (_) => _isHovered = true,
      onExit: (_) => setState(() => _isHovered = false),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: widget.pointerClaims.claim,
        onPointerHover: widget.pointerClaims.claim,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ContextBarPanel(editorContext: _editor, tab: _tab),
        ),
      ),
    ),
  );

  /// Where the bar goes, or null while it should stay out of the way.
  _Place? _findPlace() {
    if (_editor.tool.activeTool.isInteracting) return null;
    if (_editor.textEdit.session != null) return null;
    final selection = ResolvedSelection.of(_editor);
    if (selection.features.isEmpty) return null;

    final camera = _editor.camera;
    final frame = selection.frame;
    final avoid = selectionChromeBounds(frame, camera);
    final viewport = Offset.zero & _editor.viewport.size;
    if (!avoid.overlaps(viewport)) return null;
    final nodes = {..._editor.selection.selectedNodeIds};
    final view = (camera.location, camera.zoom, viewport.size);
    if (_place case final held?
        when _isHovered && held.view == view && setEquals(held.nodes, nodes)) {
      return held;
    }
    return (
      nodes: nodes,
      view: view,
      layout: ContextBarLayout(
        avoid: avoid,
        centerX: camera.worldToScreen(frame.center).dx,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/models/node.dart';
import 'package:squiggle_flutter/widgets/squiggle_button.dart';

void jumpBackToContent(EditorContext context) {
  final nodes = context.document.nodes;
  if (nodes.isEmpty || context.viewportSize == Size.zero) return;

  final camera = context.camera;
  final closest = Node.closestTo(camera.location, nodes);

  context.cancelViewportMotion();
  camera.centerOn(closest.center(), context.viewportSize);
  context.notifyViewportChanged();
}

class BackToContent extends StatelessWidget {
  const BackToContent({super.key, required this.editorContext});

  final EditorContext editorContext;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: editorContext,
      builder: (context, _) {
        final nodesOnScreen = editorContext.camera.getNodesInViewport(
          editorContext.document,
          editorContext.viewportSize,
        );

        if (nodesOnScreen.isNotEmpty || editorContext.document.nodes.isEmpty) {
          return SizedBox.shrink();
        }

        return SquiggleButton(
          onPressed: () => jumpBackToContent(editorContext),
          icon: Icons.center_focus_strong_rounded,
          label: 'Back to content',
          variant: SquiggleButtonVariant.secondary,
        );
      },
    );
  }
}

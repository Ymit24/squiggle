import 'package:flutter/material.dart';
import 'package:squiggle_flutter/editor/brush_controller.dart';
import 'package:squiggle_flutter/editor/click_target.dart';
import 'package:squiggle_flutter/editor/history/history.dart';
import 'package:squiggle_flutter/editor/resolved_selection.dart';
import 'package:squiggle_flutter/editor/selection_model.dart';
import 'package:squiggle_flutter/editor/text_edit_model.dart';
import 'package:squiggle_flutter/editor/tool_model.dart';
import 'package:squiggle_flutter/editor/widgets/context_menu.dart';
import 'package:squiggle_flutter/models/camera.dart';
import 'package:squiggle_flutter/models/document.dart';
import 'package:squiggle_flutter/models/feature.dart';
import 'package:squiggle_flutter/models/text_feature_placement.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/tools/brush_preview_tool.dart';
import 'package:squiggle_flutter/tools/drawing_tool.dart';
import 'package:squiggle_flutter/tools/tool.dart';
import 'package:squiggle_flutter/widgets/preferences_panel.dart';
import 'package:squiggle_flutter/widgets/squiggle_context_menu.dart';

/// Top-level editor state, owned by the document UI and passed around to
/// tools, render objects, blocs, and services.
///
/// Observers may listen to the whole context (anything changed) or to the
/// individual sub-models exposed below.
class EditorContext extends ChangeNotifier {
  EditorContext({
    required this.document,
    SelectionModel? selection,
    ToolModel? tool,
    History? history,
    TextEditModel? textEdit,
  }) : _selection = selection ?? SelectionModel(),
       _tool = tool ?? ToolModel(),
       _history = history ?? History(document: document),
       _textEdit = textEdit ?? TextEditModel(),
       brushes = BrushController(document.session) {
    brushes.addListener(_onBrushChanged);
    _selection.addListener(_forward);
    _tool.addListener(_forward);
    _history.addListener(_forward);
    _textEdit.addListener(_forward);
  }

  final Document document;
  final SelectionModel _selection;
  final ToolModel _tool;
  final History _history;
  final TextEditModel _textEdit;

  final BrushController brushes;

  /// Viewport size in screen pixels, written by the viewport widget.
  Size viewportSize = Size.zero;

  // TODO: Consider a better way to coordinate camera motion.
  VoidCallback? _cancelViewportMotion;

  /// World-space camera for the current document viewport. It belongs to the
  /// document's session, so loading a document brings its own view along.
  Camera get camera => document.session.camera;

  SelectionModel get selection => _selection;

  ToolModel get tool => _tool;

  History get history => _history;

  TextEditModel get textEdit => _textEdit;

  /// Fresh defaults for the active creation tool, never its mutable template.
  FeatureKind? get drawingInspectorKind {
    if (tool.activeTool case DrawingTool drawingTool) {
      final kind = drawingTool.createDrawingKind();
      brushes.active.applyTo(kind);
      return kind;
    }
    return null;
  }

  Future<void> openPreferences(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => const PreferencesPanel(),
  );

  void openContextMenuAt(
    BuildContext context,
    Offset localScreenPosition,
    Offset worldPosition, {
    required ImageRepository imageRepository,
  }) {
    final node = document.nodeAtPoint(worldPosition);
    if (node != null && !ResolvedSelection.of(this).nodes.contains(node)) {
      final (:target, :scope) = clickTarget(this, node);
      selection
        ..enterGroup(scope)
        ..setSelection([target]);
    }

    showSquiggleContextMenu(
      context: context,
      builder: (_) => ContextMenu(
        localScreenPosition: localScreenPosition,
        editorContext: this,
        imageRepository: imageRepository,
      ),
    );
  }

  void attachViewportMotionCanceller(VoidCallback cancel) {
    _cancelViewportMotion = cancel;
  }

  void detachViewportMotionCanceller(VoidCallback cancel) {
    if (_cancelViewportMotion == cancel) _cancelViewportMotion = null;
  }

  void cancelViewportMotion() => _cancelViewportMotion?.call();

  /// Notifies observers that the camera or viewport changed.
  void notifyViewportChanged() => notifyListeners();

  /// Notifies observers that tool overlays such as hover outlines changed.
  void notifyOverlayChanged() => notifyListeners();

  /// Selects everything in the entered group, or on the canvas.
  void selectAll() => selection.setSelection(
    document.membersOf(ResolvedSelection.of(this).enteredGroup?.id),
  );

  /// Steps out one level: selects the entered group and leaves it, or clears
  /// the selection at the root.
  void escapeSelection() {
    final entered = ResolvedSelection.of(this).enteredGroup;
    if (entered == null) {
      selection.clearSelection();
      return;
    }
    selection
      ..enterGroup(entered.groupId)
      ..setSelection([entered.id]);
  }

  /// Deletes the selected units as one undo entry.
  void deleteSelection() {
    final selected = selection.selectedNodeIds;
    final units = ResolvedSelection.of(this).units;
    // Clear first so listeners never see ids that are already gone.
    selection.clearSelection();
    try {
      history.run('Delete Selected Nodes', (t) => t.removeAll(units));
    } catch (_) {
      selection.setSelection(selected);
      rethrow;
    } finally {
      refreshSelection();
    }
  }

  /// Forgets selected ids and the entered group once they leave the document.
  void refreshSelection() {
    selection.setSelection(selection.selectedNodeIds.where(document.contains));
    final entered = selection.enteredGroupId;
    if (entered != null && !document.contains(entered)) {
      selection.enterGroup(null);
    }
  }

  void panByScreenDelta(Offset delta) {
    camera.panByScreenDelta(delta);
    notifyViewportChanged();
  }

  /// World point at the center of the current viewport, if known.
  Offset? worldCenterAtViewportCenter() {
    if (viewportSize == Size.zero) return null;
    return camera.screenToWorld(viewportSize.center(Offset.zero));
  }

  void cancelInteraction() {
    tool.activeTool.cancelInteraction(this);
  }

  void undo() {
    cancelInteraction();
    if (!history.canUndo) return;
    history.undo();
    refreshSelection();
  }

  void redo() {
    cancelInteraction();
    if (!history.canRedo) return;
    history.redo();
    refreshSelection();
  }

  /// Applies a change someone else made to this document.
  void applyExternalChange(DocumentChange change, {VoidCallback? onApplied}) =>
      history.applyExternal(
        change,
        onApplied: () {
          if (textEdit.session case EditTextEditSession(:final feature)
              when !identical(document.nodeById(feature.id), feature)) {
            endTextEdit();
          }
          refreshSelection();
          onApplied?.call();
        },
      );

  void setTool(Tool tool) => _tool.setTool(tool, this);

  void resetToSelectTool() => _tool.resetToSelectTool(this);

  /// Selects a newly committed feature when automatic tool switching is enabled.
  void selectCreatedFeature(Feature feature) {
    if (tool.isLocked) return;
    selection.setSelection([feature.id]);
  }

  void startTextEdit(TextEditSession session) => _textEdit.begin(session);

  /// Opens the inline editor for new text; the document is untouched until it
  /// commits non-empty contents. A [fixedWidth] makes it a wrapping box with
  /// [worldOrigin] as its top-left instead of an auto-sized label.
  void startCreateText(Offset worldOrigin, {double? fixedWidth}) =>
      startTextEdit(
        CreateTextEditSession(
          draft: newTextFeatureAt(
            worldOrigin,
            '',
            fixedWidth: fixedWidth,
            configureKind: brushes.active.applyTo,
          ),
        ),
      );

  void endTextEdit() => _textEdit.end();

  /// Replaces the document contents and resets transient state.
  void loadDocument(Document newDocument) {
    cancelInteraction();
    cancelViewportMotion();
    document.replaceFrom(newDocument);
    history.clear();

    selection
      ..clearSelection()
      ..enterGroup(null);
    endTextEdit();
    brushes.bindSession(document.session);
  }

  @override
  void dispose() {
    _selection.removeListener(_forward);
    _tool.removeListener(_forward);
    _history.removeListener(_forward);
    _textEdit.removeListener(_forward);
    brushes.removeListener(_onBrushChanged);
    brushes.dispose();
    super.dispose();
  }

  void _forward() => notifyListeners();

  void _onBrushChanged() {
    if (tool.activeTool case BrushPreviewTool previewTool) {
      previewTool.refreshBrushPreview(this);
    }
    notifyListeners();
  }
}

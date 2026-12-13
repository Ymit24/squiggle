import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/text_edit_model.dart';
import 'package:squiggle_flutter/models/feature.dart';

/// Applies [contents] (default: the field's current draft) as one undoable
/// step and closes the text edit; does nothing when no edit is open, which
/// happens when several commit triggers fire for the same click.
///
/// Synchronous on purpose: callers commit right before something else acts on
/// the document, such as a tool starting a drag. Set [selectCreated] to false
/// when the commit comes from a click that picks the selection itself.
void commitTextEdit(
  EditorContext context, {
  String? contents,
  bool selectCreated = true,
}) {
  final session = context.textEdit.session;
  if (session == null) return;
  final text = contents ?? context.textEdit.draft;

  switch (session) {
    case EditTextEditSession(:final feature):
      _commitEdit(context, feature, text);
    case CreateTextEditSession(:final draft, :final kind):
      if (!_isBlank(text)) {
        kind.setLabel(draft, text);
        context.history.run('Create text', (transaction) {
          transaction.add(draft);
        });
        if (selectCreated) context.selectCreatedFeature(draft);
      }
  }
  context.endTextEdit();
}

/// Text left blank would be an invisible, unselectable feature, so it is
/// removed instead; labels on other features are simply cleared.
void _commitEdit(EditorContext context, Feature feature, String text) {
  final kind = feature.kind;
  if (kind is FeatureKindText && _isBlank(text)) {
    context.selection.setSelection(
      context.selection.selectedNodeIds.where((id) => id != feature.id),
    );
    context.history.run('Delete empty text', (transaction) {
      transaction.removeAll([feature.id]);
    }, container: feature.parent);
    return;
  }
  if (kind is! LabelCapable) return;
  context.history.run('Edit text', (transaction) {
    transaction.watch([feature]);
    (kind as LabelCapable).setLabel(feature, text);
  }, container: feature.parent);
}

bool _isBlank(String text) => text.trim().isEmpty;

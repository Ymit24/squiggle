import 'package:flutter/foundation.dart';
import 'package:squiggle_flutter/editor/history/document_change.dart';
import 'package:squiggle_flutter/editor/history/edit.dart';
import 'package:squiggle_flutter/models/document.dart';

export 'package:squiggle_flutter/editor/history/document_change.dart';
export 'package:squiggle_flutter/editor/history/edit.dart';

class History extends ChangeNotifier {
  History({required this._document});
  Transaction? _active;
  final Document _document;

  final List<Commit> _undoStack = [];
  final List<Commit> _redoStack = [];
  final List<VoidCallback> _deferred = [];

  /// Set once someone else has changed the document, after which replayed
  /// records may no longer agree with each other about grouping.
  bool _hasExternalChanges = false;

  /// Called with what each commit, undo, or redo made here left behind.
  ValueChanged<DocumentChange>? onLocalChange;

  Transaction get active => _active!;
  bool get isActive => _active != null;

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void begin(String label) {
    if (_active != null) {
      throw StateError('A transaction is already active');
    }

    _active = DocumentTransaction(document: _document, label: label);
  }

  void clear() {
    if (_active != null) {
      throw StateError('Cannot clear while a transaction is active');
    }
    _active = null;
    _undoStack.clear();
    _redoStack.clear();
    _deferred.clear();
    _hasExternalChanges = false;

    notifyListeners();
  }

  /// Applies a change made elsewhere, outside the undo stacks, then calls
  /// [onApplied]. It waits for an open transaction to close, which would
  /// otherwise record the change as its own or revert it when cancelled.
  void applyExternal(DocumentChange change, {VoidCallback? onApplied}) {
    _deferred.add(() {
      change.applyTo(_document);
      _hasExternalChanges = true;
      _repairIfShared();
      notifyListeners();
      onApplied?.call();
    });
    if (_active == null) _applyDeferred();
  }

  void undo() {
    if (_undoStack.isEmpty) {
      throw StateError('No commits to undo');
    }
    if (_active != null) {
      throw StateError('Cannot undo while a transaction is active');
    }

    final commit = _undoStack.last;
    commit.undo(_document);
    _repairIfShared();
    _undoStack.removeLast();
    _redoStack.add(commit);

    onLocalChange?.call(commit.before);
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty) {
      throw StateError('No commits to redo');
    }
    if (_active != null) {
      throw StateError('Cannot redo while a transaction is active');
    }

    final commit = _redoStack.last;
    commit.redo(_document);
    _repairIfShared();
    _redoStack.removeLast();
    _undoStack.add(commit);

    onLocalChange?.call(commit.after);
    notifyListeners();
  }

  void commit() {
    if (_active == null) {
      throw StateError('No transaction is active');
    }

    final commit = _active!.commit();
    _active = null;

    if (commit != null) {
      _undoStack.add(commit);
      _redoStack.clear();

      onLocalChange?.call(commit.after);
      notifyListeners();
    }
    _applyDeferred();
  }

  void cancel() {
    if (_active == null) {
      throw StateError('No transaction is active');
    }

    _active!.cancel();
    _active = null;

    notifyListeners();
    _applyDeferred();
  }

  void run(String label, void Function(Transaction transaction) action) {
    begin(label);
    try {
      action(_active!);
      commit();
    } catch (_) {
      cancel();
      rethrow;
    }
  }

  void _repairIfShared() {
    if (_hasExternalChanges) _document.repair();
  }

  void _applyDeferred() {
    final deferred = List.of(_deferred);
    _deferred.clear();
    for (final apply in deferred) {
      apply();
    }
  }
}

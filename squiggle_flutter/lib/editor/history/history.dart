import 'package:flutter/foundation.dart';
import 'package:squiggle_flutter/editor/history/edit.dart';
import 'package:squiggle_flutter/models/document.dart';

export 'package:squiggle_flutter/editor/history/edit.dart';

class History extends ChangeNotifier {
  History({required this._document, this.reactions = const []});

  /// Run as each edit commits; see [CommitReaction].
  final List<CommitReaction> reactions;

  Transaction? _active;
  final Document _document;

  final List<Commit> _undoStack = [];
  final List<Commit> _redoStack = [];

  Transaction get active => _active!;
  bool get isActive => _active != null;

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void begin(String label) {
    if (_active != null) {
      throw StateError('A transaction is already active');
    }

    _active = DocumentTransaction(
      document: _document,
      label: label,
      reactions: reactions,
    );
  }

  void clear() {
    if (_active != null) {
      throw StateError('Cannot clear while a transaction is active');
    }
    _active = null;
    _undoStack.clear();
    _redoStack.clear();

    notifyListeners();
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
    _undoStack.removeLast();
    _redoStack.add(commit);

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
    _redoStack.removeLast();
    _undoStack.add(commit);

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

      notifyListeners();
    }
  }

  void cancel() {
    if (_active == null) {
      throw StateError('No transaction is active');
    }

    _active!.cancel();
    _active = null;

    notifyListeners();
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
}

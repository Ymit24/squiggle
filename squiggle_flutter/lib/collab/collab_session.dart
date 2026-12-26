import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:squiggle_flutter/collab/host_server.dart';
import 'package:squiggle_flutter/collab/participant.dart';
import 'package:squiggle_flutter/collab/peer.dart';
import 'package:squiggle_flutter/database/image_references.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/editor/history/history.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:web_socket/web_socket.dart';

/// Keeps one open document in step with other people's copies of it.
///
/// The host decides the order of changes: guests send theirs to it, and it
/// sends every change, in the order it applied them, to every guest, the
/// sender included. Concurrent edits to one node therefore settle on the same
/// state everywhere, with the last one winning.
class CollabSession extends ChangeNotifier {
  CollabSession({
    required this.context,
    required this.imageRepository,
    required this.documentId,
    required this.documentName,
    this.id = hostId,
    String name = '',
    this._server,
  }) : name = name.isEmpty ? _defaultName(id) : name {
    context.document.randomIds = true;
    context.history.onLocalChange = _sendChange;
    context.selection.addListener(_schedulePresence);
    _server?.guests.listen(_welcome);
    if (isHost) {
      _heartbeat = Timer.periodic(
        _heartbeatInterval,
        (_) => _send({'type': 'ping'}),
      );
    }
  }

  static const hostId = 0;

  /// The host is never silent for longer, so a guest that hears nothing for
  /// much longer knows it is gone. Browsers can't ping a socket to find out.
  static const _heartbeatInterval = Duration(seconds: 5);
  static const _presenceInterval = Duration(milliseconds: 33);

  final EditorContext context;
  final ImageRepository imageRepository;
  final String documentId;
  final String documentName;

  /// This editor's number in the session; guests count up from 1.
  final int id;
  final String name;
  final HostServer? _server;

  /// Everyone else, by id.
  final Map<int, Participant> participants = {};
  final List<Peer> _peers = [];
  int _lastGuestId = hostId;
  Offset? _cursor;
  Timer? _presenceTimer;
  Timer? _heartbeat;
  bool _disposed = false;

  bool get isHost => id == hostId;

  /// Links others can join with; empty for a guest.
  List<String> get links => _server?.links ?? const [];

  /// Handles what [peer] sends until it disconnects.
  Future<void> attach(
    Peer peer,
    StreamIterator<Map<String, dynamic>> inbox,
  ) async {
    _peers.add(peer);
    _schedulePresence();
    notifyListeners();
    try {
      while (await inbox.moveNext() && !_disposed) {
        _receive(peer, inbox.current);
      }
    } on Object catch (error) {
      debugPrint('Collab: dropping a peer: $error');
      unawaited(peer.close());
    }
    if (!_disposed) _detach(peer);
  }

  /// Shares this editor's pointer, or null when it leaves the canvas.
  void moveCursor(Offset? world) {
    _cursor = world;
    _schedulePresence();
  }

  @override
  void dispose() {
    _disposed = true;
    _presenceTimer?.cancel();
    _heartbeat?.cancel();
    context.history.onLocalChange = null;
    context.selection.removeListener(_schedulePresence);
    context.document.randomIds = false;
    unawaited(_server?.close());
    for (final peer in _peers) {
      unawaited(peer.close());
    }
    super.dispose();
  }

  static String _defaultName(int id) => id == hostId ? 'Host' : 'Guest $id';

  /// Sends a new guest the whole document, then keeps it up to date.
  Future<void> _welcome(WebSocket socket) async {
    // Mid-gesture, the document holds state that may never be committed.
    while (context.history.isActive) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    if (_disposed) return socket.close();

    final document = context.document.toDataModel();
    final id = ++_lastGuestId;
    final peer = Peer(socket, id: id, imageRepository: imageRepository)
      ..send({
        'type': 'welcome',
        'id': id,
        'name': documentName,
        'document': document.toJson(),
      }, images: imageHashesIn(document.nodes));
    for (final participant in participants.values) {
      peer.send(participant.toJson());
    }
    await attach(peer, StreamIterator(peer.messages));
  }

  void _receive(Peer from, Map<String, dynamic> message) {
    switch (message['type']) {
      case 'change':
        final change = DocumentChange.fromJson(
          message['change'] as Map<String, dynamic>,
        );
        context.applyExternalChange(
          change,
          onApplied: isHost ? () => _sendChange(change) : null,
        );
      case 'presence':
        // A guest may only speak for itself.
        final participant = Participant.fromJson(
          message,
          id: isHost ? from.id : null,
        );
        participants[participant.id] = participant;
        if (isHost) _send(participant.toJson(), except: from);
        notifyListeners();
      case 'left' when !isHost:
        participants.remove(message['id']);
        notifyListeners();
    }
  }

  void _detach(Peer peer) {
    _peers.remove(peer);
    if (!isHost) return;
    participants.remove(peer.id);
    _send({'type': 'left', 'id': peer.id});
    notifyListeners();
  }

  void _sendChange(DocumentChange change) => _send({
    'type': 'change',
    'change': change.toJson(),
  }, images: imageHashesIn(change.nodes.values.nonNulls));

  void _send(
    Map<String, dynamic> message, {
    Iterable<String> images = const [],
    Peer? except,
  }) {
    for (final peer in _peers) {
      if (peer != except) peer.send(message, images: images);
    }
  }

  /// Sends at most one presence message per [_presenceInterval].
  void _schedulePresence() => _presenceTimer ??= Timer(_presenceInterval, () {
    _presenceTimer = null;
    _send(
      Participant(
        id: id,
        name: name,
        cursor: _cursor,
        selection: context.selection.selectedNodeIds,
      ).toJson(),
    );
  });
}

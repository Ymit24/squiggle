import 'dart:async';

import 'package:data_models/data_models.dart' as data;
import 'package:flutter/foundation.dart';
import 'package:squiggle_flutter/collab/collab_session.dart';
import 'package:squiggle_flutter/collab/host_server.dart';
import 'package:squiggle_flutter/collab/peer.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/repositories/active_document_coordinator.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:web_socket/web_socket.dart';

/// Owns the optional [session] sharing the open document: null until the user
/// hosts or joins, and ended when another document is opened.
class Collab extends ChangeNotifier {
  Collab({
    required this.context,
    required this.activeDocument,
    required this.imageRepository,
    this.silenceLimit = const Duration(seconds: 30),
  }) {
    activeDocument.addListener(_onDocumentChanged);
  }

  static const defaultPort = 4040;

  final EditorContext context;
  final ActiveDocumentCoordinator activeDocument;
  final ImageRepository imageRepository;

  /// How long a guest waits to hear from the host before giving up on it.
  final Duration silenceLimit;

  /// The name and port last used.
  String name = '';
  int port = defaultPort;

  CollabSession? _session;
  String? _error;
  bool _busy = false;

  CollabSession? get session => _session;

  /// Why the last session ended or could not start.
  String? get error => _error;

  /// Whether a host or join is in progress.
  bool get busy => _busy;

  String get _joinFailure {
    const failure =
        "Couldn't join. Check the link and that the host is still sharing.";
    return kIsWeb
        ? '$failure Your browser may also be blocking local network access.'
        : failure;
  }

  Future<void> host() =>
      _attempt("Couldn't start hosting. Is port $port in use?", () async {
        final server = await HostServer.bind(port);
        _start(
          CollabSession(
            context: context,
            imageRepository: imageRepository,
            documentId: activeDocument.activeId!,
            documentName: activeDocument.documentList.documents
                .firstWhere((info) => info.id == activeDocument.activeId)
                .name,
            name: name,
            server: server,
          ),
        );
      });

  /// Copies the host's document into the library and edits it together.
  Future<void> join(String link) => _attempt(_joinFailure, () async {
    final socket = await _connect(Uri.parse(link.trim()));
    try {
      await _joinOver(socket);
    } on Object {
      socket.close().ignore();
      rethrow;
    }
  });

  void leave() => _end(null);

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    activeDocument.removeListener(_onDocumentChanged);
    final session = _session;
    _session = null;
    session?.dispose();
    super.dispose();
  }

  Future<WebSocket> _connect(Uri url) {
    final connecting = WebSocket.connect(url);
    // Browsers hold the connection while asking the user to allow local
    // network access, so give them time to answer.
    const limit = Duration(seconds: kIsWeb ? 60 : 10);
    return connecting.timeout(
      limit,
      onTimeout: () {
        // A connection made after giving up would linger as a silent guest.
        connecting.then((socket) => socket.close()).ignore();
        throw TimeoutException('No answer from $url', limit);
      },
    );
  }

  Future<void> _joinOver(WebSocket socket) async {
    final host = Peer(
      socket,
      id: CollabSession.hostId,
      imageRepository: imageRepository,
      silenceLimit: silenceLimit,
    );
    final inbox = StreamIterator(host.messages);
    if (!await inbox.moveNext()) throw WebSocketConnectionClosed();
    final welcome = inbox.current;
    final documentName = welcome['name'] as String;
    final created = await activeDocument.createDocument(
      name: documentName,
      content: data.Document.fromJson(
        welcome['document'] as Map<String, dynamic>,
      ),
    );

    final session = CollabSession(
      context: context,
      imageRepository: imageRepository,
      documentId: created.id,
      documentName: documentName,
      id: welcome['id'] as int,
      name: name,
    );
    _start(session);
    unawaited(
      session.attach(host, inbox).then((_) {
        if (_session == session) _end('Disconnected from the host.');
      }),
    );
  }

  Future<void> _attempt(String failure, Future<void> Function() action) async {
    if (_busy) return;
    leave();
    _error = null;
    _busy = true;
    notifyListeners();
    try {
      await action();
    } on Object catch (error) {
      debugPrint('Collab: $error');
      _error = failure;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _start(CollabSession session) {
    _session = session..addListener(notifyListeners);
    notifyListeners();
  }

  void _end(String? error) {
    final session = _session;
    if (session == null) return;
    _session = null;
    _error = error;
    session.dispose();
    notifyListeners();
  }

  void _onDocumentChanged() {
    if (_session case final session?
        when session.documentId != activeDocument.activeId) {
      leave();
    }
  }
}

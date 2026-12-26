import 'dart:async';
import 'dart:convert';

import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:web_socket/web_socket.dart';

/// The far end of one WebSocket: the host for a guest, or one of the host's
/// guests. Messages are JSON objects; image bytes travel with the first
/// message that needs them.
class Peer {
  Peer(
    this._socket, {
    required this.id,
    required this._imageRepository,
    this.silenceLimit,
  });

  final int id;

  /// Gives up on the other end after hearing nothing for this long.
  final Duration? silenceLimit;
  final WebSocket _socket;
  final ImageRepository _imageRepository;

  /// Hashes of the images the other end already has.
  final Set<String> _images = {};
  Future<void> _sending = Future.value();

  // Timed here, not on [messages]: a generator cannot be cancelled while it
  // waits, so a timeout outside it would never be delivered.
  Stream<WebSocketEvent> get _events => switch (silenceLimit) {
    null => _socket.events,
    final limit => _socket.events.timeout(limit),
  };

  /// Incoming messages, each yielded once the images it carries are stored.
  Stream<Map<String, dynamic>> get messages async* {
    await for (final event in _events) {
      if (event is! TextDataReceived) continue;
      final message = jsonDecode(event.text) as Map<String, dynamic>;
      for (final encoded in message['images'] as List<dynamic>) {
        final imported = await _imageRepository.importPngBytes(
          base64Decode(encoded as String),
        );
        if (imported != null) _images.add(imported.imageId);
      }
      yield message;
    }
  }

  /// Queues [message], attaching whichever of [images] the other end lacks.
  void send(
    Map<String, dynamic> message, {
    Iterable<String> images = const [],
  }) {
    _sending = _sending.then((_) async {
      final attached = [
        for (final hash in images.where(_images.add))
          if (await _imageRepository.readPngBytes(hash) case final bytes?)
            base64Encode(bytes),
      ];
      try {
        _socket.sendText(jsonEncode({...message, 'images': attached}));
      } on WebSocketConnectionClosed {
        // The disconnect is handled where messages are read.
      }
    });
  }

  /// Closes the socket after everything queued has been sent.
  Future<void> close() => _sending.then((_) async {
    try {
      await _socket.close();
    } on WebSocketConnectionClosed {
      // The other end closed it first.
    }
  });
}

import 'dart:async';
import 'dart:io' hide WebSocket;
import 'dart:math';

import 'package:web_socket/io_web_socket.dart';
import 'package:web_socket/web_socket.dart';

/// Listens for guests on every network interface. Only requests for the secret
/// path in [links] are accepted, so having the link is the invitation.
class HostServer {
  HostServer._(this._server, this._path, this.links);

  final HttpServer _server;
  final String _path;

  /// One link per address of this machine, the likeliest one first.
  final List<String> links;

  Stream<WebSocket> get guests => _server.asyncExpand(_accept);

  /// Throws a [SocketException] if [port] is taken; 0 picks a free one.
  static Future<HostServer> bind(int port) async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    final random = Random.secure();
    final path =
        '/${List.generate(8, (_) => random.nextInt(36).toRadixString(36)).join()}';
    return HostServer._(server, path, [
      for (final address in await _localAddresses())
        'ws://$address:${server.port}$path',
    ]);
  }

  Future<void> close() => _server.close(force: true);

  /// The guest behind [request], if it asked for the secret path.
  Stream<WebSocket> _accept(HttpRequest request) async* {
    if (request.uri.path != _path ||
        !WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.notFound;
      unawaited(request.response.close());
      return;
    }
    try {
      final socket = await WebSocketTransformer.upgrade(request);
      // Notices guests that vanish without closing.
      socket.pingInterval = const Duration(seconds: 5);
      yield IOWebSocket.fromWebSocket(socket);
    } on Exception {
      // They hung up mid-handshake; keep listening for others.
    }
  }

  static Future<List<String>> _localAddresses() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    // Container and VM bridges have addresses no other machine can reach.
    final virtual = RegExp('^(docker|br-|veth|virbr|vmnet|vboxnet)');
    final addresses = [
      for (final interface in interfaces)
        if (!interface.name.startsWith(virtual))
          for (final address in interface.addresses) address.address,
    ]..sort((a, b) => _rank(a).compareTo(_rank(b)));
    return addresses.isEmpty ? ['127.0.0.1'] : addresses;
  }

  /// Home and office networks first.
  static int _rank(String address) {
    if (address.startsWith('192.168.')) return 0;
    if (address.startsWith('10.')) return 1;
    if (RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(address)) return 2;
    return 3;
  }
}

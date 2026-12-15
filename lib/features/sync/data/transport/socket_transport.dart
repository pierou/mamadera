import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:logger/logger.dart';

import '../../../../core/services/app_logger.dart';
import '../../domain/model/sync_failure.dart';
import '../../domain/model/sync_limits.dart';
import '../../domain/repositories/transport.dart';

/// `dart:io` sockets, as the only place in the sync feature that knows what a
/// socket is.
///
/// Two deliberate choices:
///
/// * **`tcpNoDelay`** — the handshake is six small request/response messages,
///   and Nagle on a request/response protocol is 40 ms of latency per round trip
///   spent waiting for an acknowledgement that is already on its way.
/// * **`anyIPv4`, stable port with ephemeral fallback** — the listener binds
///   [SyncLimits.syncPort] so a pairing made over QR stays dialable next
///   session. The QR carries the actually-bound port, so when the stable bind
///   fails (a collision, or a firewall holding the port) an ephemeral port
///   keeps the first pairing working: a collision shows up as a different port
///   number, not a fault (QR pairing plan §2.1).
final Logger _logger = appLogger();

/// `tcpNoDelay` on both halves of a connection.
///
/// The handshake is six small request/response messages; Nagle on a
/// request/response protocol is 40 ms per round trip spent waiting for an
/// acknowledgement that is already on its way.
void _applySocketOptions(Socket socket) {
  try {
    socket.setOption(SocketOption.tcpNoDelay, true);
  } on Object catch (error) {
    // A platform that refuses the option still works, just slower.
    _logger.d('sync: tcpNoDelay refused (${error.runtimeType})');
  }
}

class SocketSyncTransport implements SyncTransport {
  const SocketSyncTransport();

  @override
  Future<SyncListener> listen() async {
    final server = await _bindListeningSocket();
    _logger.d('sync: listening on ${server.port}');
    return _ServerSocketListener(server);
  }

  /// Binds the stable sync port, falling back to an ephemeral port when the
  /// stable bind fails (QR pairing plan D-8): the listener exists only while a
  /// session is wanted, so a collision costs a different port number in the
  /// QR, never a failed pairing. The caller reads the actually-bound port from
  /// the listener either way.
  Future<ServerSocket> _bindListeningSocket() async {
    try {
      return await ServerSocket.bind(
        InternetAddress.anyIPv4,
        SyncLimits.syncPort,
        shared: false,
      );
    } on Object catch (error) {
      _logger.d('sync: stable port ${SyncLimits.syncPort} unavailable '
          '(${error.runtimeType}) — falling back to ephemeral');
      try {
        return await ServerSocket.bind(InternetAddress.anyIPv4, 0,
            shared: false);
      } on Object catch (fallbackError) {
        throw SyncFailure(
          SyncFailureReason.transportFailed,
          detail: 'listen: ${fallbackError.runtimeType}',
        );
      }
    }
  }

  @override
  Future<SyncPipe> connect(
    String host,
    int port, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final Socket socket;
    try {
      socket = await Socket.connect(
        InternetAddress(host),
        port,
        timeout: timeout,
      );
    } on Object catch (error) {
      // No peer address ever reaches the screen; see `SyncFailure`.
      throw SyncFailure(
        SyncFailureReason.transportFailed,
        detail: 'connect ${error.runtimeType}',
      );
    }
    _applySocketOptions(socket);
    return _SocketPipe(socket);
  }
}

class _ServerSocketListener implements SyncListener {
  _ServerSocketListener(this._server);

  final ServerSocket _server;
  StreamSubscription<Socket>? _subscription;
  final List<void Function(Socket)> _waiters = <void Function(Socket)>[];
  final List<void Function(Object)> _failers = <void Function(Object)>[];
  bool _closed = false;

  @override
  int get port => _server.port;

  @override
  Future<SyncPipe> nextPeer() {
    if (_closed) {
      throw const SyncFailure(SyncFailureReason.cancelled,
          detail: 'listener closed');
    }
    final completer = Completer<SyncPipe>();
    void accept(Socket socket) {
      _applySocketOptions(socket);
      if (!completer.isCompleted) completer.complete(_SocketPipe(socket));
    }

    void fail(Object error) {
      if (!completer.isCompleted) {
        completer.completeError(
          SyncFailure(
            SyncFailureReason.transportFailed,
            detail: 'accept: ${error.runtimeType}',
          ),
        );
      }
    }

    _waiters.add(accept);
    _failers.add(fail);
    _subscription ??= _server.listen(
      (socket) {
        if (_waiters.isEmpty) {
          // Nobody is waiting for a peer: refuse loudly rather than hold a
          // connection open that no session will ever read.
          socket.destroy();
          return;
        }
        _waiters.removeAt(0)(socket);
      },
      onError: (Object error) {
        final failers = List<void Function(Object)>.of(_failers);
        _failers.clear();
        for (final failer in failers) {
          failer(error);
        }
      },
      onDone: () {
        final failers = List<void Function(Object)>.of(_failers);
        _failers.clear();
        for (final failer in failers) {
          failer(const SocketException('listener closed'));
        }
      },
      cancelOnError: false,
    );
    return completer.future;
  }

  @override
  Future<void> close() async {
    _closed = true;
    _waiters.clear();
    _failers.clear();
    await _subscription?.cancel();
    _subscription = null;
    await _server.close();
  }
}

class _SocketPipe implements SyncPipe {
  _SocketPipe(this._socket);

  final Socket _socket;

  @override
  Future<void> send(Uint8List bytes) async {
    try {
      _socket.add(bytes);
      await _socket.flush();
    } on Object catch (error) {
      throw SyncFailure(
        SyncFailureReason.transportFailed,
        detail: 'write ${error.runtimeType}',
      );
    }
  }

  @override
  Stream<Uint8List> get inbound => _socket;

  @override
  Future<void> close() async {
    try {
      await _socket.close();
    } on Object catch (error) {
      // A socket already reset by the peer is not a sync failure worth raising:
      // the session has its own outcome by then.
      _logger.d('sync: close (${error.runtimeType})');
    }
    _socket.destroy();
  }

  @override
  String get remoteDescription => '${_socket.remoteAddress.address}:'
      '${_socket.remotePort}';

  @override
  String? get remoteHost => _socket.remoteAddress.address;
}

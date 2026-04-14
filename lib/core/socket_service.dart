import 'package:multiplayer_demo/core/api_service.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class SocketService {
  static io.Socket? socket;
  static bool _isConnecting = false;

  static bool get isConnected => socket?.connected == true;

  static Future<void> connect({
    required String userId,
    String? name,
    String? lastName,
    String? username,
  }) async {
    if (socket != null && socket!.connected) {
      return;
    }

    if (_isConnecting) return;
    _isConnecting = true;

    socket?.dispose();
    socket = null;

    socket = io.io(
      ApiService.socketBaseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(10)
          .setReconnectionDelay(1000)
          .setAuth({
            'userId': userId,
            'name': name ?? '',
            'lastName': lastName ?? '',
            'username': username ?? '',
          })
          .build(),
    );

    socket!.onConnect((_) {
      _isConnecting = false;
      print('Socket conectado: ${socket!.id}');

      socket!.emit('addUser', {
        'userId': userId,
        'name': name ?? '',
        'lastName': lastName ?? '',
        'username': username ?? '',
      });
    });

    socket!.onDisconnect((_) {
      print('Socket desconectado');
    });

    socket!.onConnectError((e) {
      _isConnecting = false;
      print('Socket connect error: $e');
    });

    socket!.onError((e) {
      print('Socket error: $e');
    });

    socket!.connect();

    await waitUntilConnected();
  }

  static Future<void> waitUntilConnected({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final start = DateTime.now();

    while (!(socket?.connected == true)) {
      await Future.delayed(const Duration(milliseconds: 150));

      if (DateTime.now().difference(start) > timeout) {
        throw Exception('No se pudo conectar el socket');
      }
    }
  }

  static void findMatch(Map<String, dynamic> userData) {
    if (socket?.connected != true) {
      print('findMatch cancelado: socket no conectado');
      return;
    }

    print('Emit findMatch: $userData');
    socket!.emit('findMatch', userData);
  }

  static void cancelMatch(String userId) {
    socket?.emit('cancelMatchmaking', {'userId': userId});
  }

  static void onMatchFound(Function(dynamic) handler) {
    socket?.off('matchFound');
    socket?.on('matchFound', handler);
  }

  static void onMatchError(Function(dynamic) handler) {
    socket?.off('matchError');
    socket?.on('matchError', handler);
  }

  static void offMatchFound() {
    socket?.off('matchFound');
  }

  static void offMatchError() {
    socket?.off('matchError');
  }

  static void sendMove(Map<String, dynamic> data) {
  if (socket?.connected != true) {
    print('sendMove cancelado: socket no conectado');
    return;
  }

  print('Emit sendMove: $data');
  socket!.emit('sendMove', data);
}

static void onListenerMove(Function(dynamic) handler) {
  socket?.off('listenerMove');
  socket?.on('listenerMove', handler);
}

static void offListenerMove() {
  socket?.off('listenerMove');
}

static void onMoveError(Function(dynamic) handler) {
  socket?.off('moveError');
  socket?.on('moveError', handler);
}

static void offMoveError() {
  socket?.off('moveError');
}

static void playerReady({
  required String gameId,
  required String playerId,
  int time = 20,
}) {
  if (socket?.connected != true) return;

  socket!.emit('playerReady', {
    'gameId': gameId,
    'playerId': playerId,
    'time': time,
  });
}

static void onAllPlayersReady(Function(dynamic) handler) {
  socket?.off('allPlayersReady');
  socket?.on('allPlayersReady', handler);
}

static void offAllPlayersReady() {
  socket?.off('allPlayersReady');
}

  static void onNewMessage(Function(dynamic) handler) {
    socket?.off('new_message');
    socket?.on('new_message', handler);
  }

  static void offNewMessage() {
    socket?.off('new_message');
  }

  static void onMessageRead(Function(dynamic) handler) {
    socket?.off('message_read');
    socket?.on('message_read', handler);
  }

  static void offMessageRead() {
    socket?.off('message_read');
  }

  static void sendGameMessage({
    required String gameId,
    required String userId,
    required String username,
    required String content,
  }) {
    if (socket?.connected != true) {
      print('sendGameMessage cancelado: socket no conectado');
      return;
    }

    final data = {
      'gameId': gameId,
      'userId': userId,
      'username': username,
      'content': content.trim(),
    };

    print('Emit sendGameMessage: $data');
    socket!.emit('sendGameMessage', data);
  }

  static void onReceiveGameMessage(Function(dynamic) handler) {
    socket?.off('receiveGameMessage');
    socket?.on('receiveGameMessage', handler);
  }

  static void offReceiveGameMessage() {
    socket?.off('receiveGameMessage');
  }

  static void disconnect() {
    socket?.disconnect();
    socket?.dispose();
    socket = null;
    _isConnecting = false;
  }
}
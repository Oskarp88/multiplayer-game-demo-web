import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:multiplayer_demo/core/socket_service.dart';
import 'package:multiplayer_demo/models/game_chat_message.dart';
import 'package:multiplayer_demo/models/user_model.dart';

class GamePage4Players extends StatefulWidget {
  final String accessToken;
  final UserModel user;
  final String gameId;
  final String currentTurnPlayerId;
  final List<Map<String, dynamic>> players;

  const GamePage4Players({
    super.key,
    required this.accessToken,
    required this.user,
    required this.gameId,
    required this.currentTurnPlayerId,
    required this.players,
  });

  @override
  State<GamePage4Players> createState() => _GamePage4PlayersState();
}

class _GamePage4PlayersState extends State<GamePage4Players> {
  static const int defaultTurnSeconds = 20;
  static const int boardLength = 16;

  final List<String> board = List.filled(boardLength, '');
  Timer? turnTimer;

  late List<Map<String, dynamic>> orderedPlayers;
  late Map<String, String> playerSymbols;

  String currentTurnPlayerId = '';
  bool movePending = false;
  String status = 'Esperando inicio...';

  final Map<String, int> playerTimes = {};

  bool get isMyTurn => currentTurnPlayerId == widget.user.id;

  final TextEditingController chatCtrl = TextEditingController();
  final ScrollController chatScrollCtrl = ScrollController();
  final List<GameChatMessage> chatMessages = [];

  bool chatExpanded = false;

  @override
  void initState() {
    super.initState();

    orderedPlayers = _buildOrderedPlayers();
    playerSymbols = _buildPlayerSymbols();
    currentTurnPlayerId = widget.currentTurnPlayerId;

    for (final p in orderedPlayers) {
      final id = (p['userId'] ?? '').toString();
      playerTimes[id] = defaultTurnSeconds;
    }

    _bindSocketEvents();

    SocketService.playerReady(
      gameId: widget.gameId,
      playerId: widget.user.id,
      time: defaultTurnSeconds,
    );

    _syncTimersForCurrentTurn(resetActive: true);
    _refreshStatus();
    _startTurnTimer();
  }

  List<Map<String, dynamic>> _buildOrderedPlayers() {
    final players = List<Map<String, dynamic>>.from(widget.players);
    final myIndex = players.indexWhere(
      (p) => (p['userId'] ?? '').toString() == widget.user.id,
    );

    if (myIndex <= 0) return players;

    final rotated = <Map<String, dynamic>>[];
    rotated.addAll(players.sublist(myIndex));
    rotated.addAll(players.sublist(0, myIndex));
    return rotated;
  }

  Map<String, String> _buildPlayerSymbols() {
    const symbols = ['A', 'B', 'C', 'D'];
    final map = <String, String>{};

    for (int i = 0; i < widget.players.length && i < symbols.length; i++) {
      final userId = (widget.players[i]['userId'] ?? '').toString();
      map[userId] = symbols[i];
    }

    return map;
  }

  void _bindSocketEvents() {
    SocketService.onListenerMove((data) {
      if (!mounted) return;

      final incomingBoard = List<dynamic>.from(data['boardState'] ?? []);
      final updatedBoard = incomingBoard.map((e) => (e ?? '').toString()).toList();
      final nextTurn = (data['currentTurnPlayerId'] ?? '').toString();

      for (int i = 0; i < board.length && i < updatedBoard.length; i++) {
        board[i] = updatedBoard[i];
      }

      setState(() {
        movePending = false;
        currentTurnPlayerId = nextTurn;
        _syncTimersForCurrentTurn(resetActive: true);
        _refreshStatus();
      });

      _startTurnTimer();
    });

    SocketService.onMoveError((data) {
      if (!mounted) return;

      final msg = (data['message'] ?? 'Movimiento inválido').toString();

      setState(() {
        movePending = false;
        _refreshStatus();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    });

    SocketService.onAllPlayersReady((data) {
      if (!mounted) return;

      setState(() {
        currentTurnPlayerId = (data['currentTurnPlayerId'] ?? '').toString();
        _syncTimersForCurrentTurn(resetActive: true);
        _refreshStatus();
      });

      _startTurnTimer();
    });

    SocketService.onReceiveGameMessage((data) {
      if (!mounted) return;

      final json = Map<String, dynamic>.from(data);
      final incoming = GameChatMessage.fromJson(json);

      if (incoming.gameId != widget.gameId) return;

      final exists = chatMessages.any((m) => m.id == incoming.id);
      if (exists) return;

      setState(() {
        chatMessages.add(incoming);
        chatExpanded = true;
      });

      _scrollChatToBottom();
    });
  }
  
  void _sendGameChat() {
    final text = chatCtrl.text.trim();
    if (text.isEmpty) return;

    SocketService.sendGameMessage(
      gameId: widget.gameId,
      userId: widget.user.id,
      username: widget.user.username,
      content: text,
    );

    setState(() {
      chatExpanded = true;
    });

    chatCtrl.clear();
    _scrollChatToBottom();
  }

  void _scrollChatToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!chatScrollCtrl.hasClients) return;
      chatScrollCtrl.animateTo(
        chatScrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _toggleChat() {
  setState(() => chatExpanded = !chatExpanded);
  if (chatExpanded) {
    _scrollChatToBottom();
  }
}

Widget _buildChatBottomSheet() {
  final collapsedHeight = 72.h;
  final expandedHeight = 0.45.sh.clamp(300.0, 430.0);

  return AnimatedContainer(
    duration: const Duration(milliseconds: 240),
    curve: Curves.easeOutCubic,
    height: chatExpanded ? expandedHeight.toDouble() : collapsedHeight,
    child: _buildChatCard(alwaysExpanded: chatExpanded),
  );
}

Widget _buildChatCard({required bool alwaysExpanded}) {
  return Card(
    elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22.r),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        InkWell(
          onTap: _toggleChat,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    alwaysExpanded
                        ? 'Chat de la partida'
                        : 'Toca para abrir el chat',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  alwaysExpanded
                      ? Icons.keyboard_arrow_down
                      : Icons.keyboard_arrow_up,
                ),
              ],
            ),
          ),
        ),
        if (alwaysExpanded) ...[
          Divider(height: 1.h),
          Expanded(
            child: chatMessages.isEmpty
                ? Center(
                    child: Text(
                      'Aún no hay mensajes',
                      style: TextStyle(fontSize: 14.sp, color: Colors.black54),
                    ),
                  )
                : ListView.builder(
                    controller: chatScrollCtrl,
                    padding: EdgeInsets.all(12.w),
                    itemCount: chatMessages.length,
                    itemBuilder: (_, index) {
                      final m = chatMessages[index];
                      final mine = m.userId == widget.user.id;

                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: 0.72.sw),
                          margin: EdgeInsets.only(bottom: 8.h),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: mine
                                ? Colors.indigo.withOpacity(0.14)
                                : Colors.grey.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mine ? 'Tú' : m.username,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: Colors.black54,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                m.content,
                                style: TextStyle(fontSize: 14.sp),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 12.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: chatCtrl,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendGameChat(),
                      decoration: InputDecoration(
                        hintText: 'Escribe al grupo...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  SizedBox(
                    height: 50.h,
                    child: FilledButton.icon(
                      onPressed: _sendGameChat,
                      icon: const Icon(Icons.send_rounded),
                      label: const Text('Enviar'),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

  void _syncTimersForCurrentTurn({required bool resetActive}) {
    for (final p in orderedPlayers) {
      final id = (p['userId'] ?? '').toString();
      if (id != currentTurnPlayerId) {
        playerTimes[id] = defaultTurnSeconds;
      }
    }

    final active = currentTurnPlayerId;
    if (active.isNotEmpty) {
      final current = playerTimes[active] ?? defaultTurnSeconds;
      if (resetActive || current <= 0 || current > defaultTurnSeconds) {
        playerTimes[active] = defaultTurnSeconds;
      }
    }
  }

  void _startTurnTimer() {
    turnTimer?.cancel();

    if (_isBoardFull()) return;

    turnTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      final activeId = currentTurnPlayerId;
      if (activeId.isEmpty) return;

      setState(() {
        final current = playerTimes[activeId] ?? defaultTurnSeconds;
        if (current > 0) {
          playerTimes[activeId] = current - 1;
        }

        if ((playerTimes[activeId] ?? 0) == 0 && activeId == widget.user.id && !movePending) {
          _autoPlay();
        }
      });
    });
  }

  void _autoPlay() {
    if (!isMyTurn || movePending) return;

    final index = board.indexWhere((cell) => cell.isEmpty);
    if (index == -1) return;

    _play(index, isAutoMove: true);
  }

  void _refreshStatus() {
    final winnerSymbol = _winner(board);

    if (winnerSymbol != null) {
      final winner = _playerNameBySymbol(winnerSymbol);
      status = winner == 'Tú' ? 'Ganaste' : 'Ganó $winner';
      turnTimer?.cancel();
      return;
    }

    if (_isBoardFull()) {
      status = 'Tablero lleno';
      turnTimer?.cancel();
      return;
    }

    final activeName = _playerNameById(currentTurnPlayerId);
    final activeSymbol = playerSymbols[currentTurnPlayerId] ?? '?';
    status = isMyTurn ? 'Tu turno ($activeSymbol)' : 'Turno de $activeName ($activeSymbol)';
  }

  String? _winner(List<String> b) {
    const wins = [
      [0, 1, 2, 3],
      [4, 5, 6, 7],
      [8, 9, 10, 11],
      [12, 13, 14, 15],
      [0, 4, 8, 12],
      [1, 5, 9, 13],
      [2, 6, 10, 14],
      [3, 7, 11, 15],
      [0, 5, 10, 15],
      [3, 6, 9, 12],
    ];

    for (final w in wins) {
      final a = b[w[0]];
      if (a.isNotEmpty && a == b[w[1]] && a == b[w[2]] && a == b[w[3]]) {
        return a;
      }
    }

    return null;
  }

  bool _isBoardFull() => board.every((cell) => cell.isNotEmpty);

  void _play(int index, {bool isAutoMove = false}) {
    if (!isMyTurn) return;
    if (movePending) return;
    if (board[index].isNotEmpty) return;
    if (_winner(board) != null) return;

    final symbol = playerSymbols[widget.user.id] ?? 'A';
    final nextBoard = List<String>.from(board);
    nextBoard[index] = symbol;

    final winner = _winner(nextBoard);
    final nextPlayState = winner != null || nextBoard.every((e) => e.isNotEmpty)
        ? 'finished'
        : 'playing';

    setState(() {
      movePending = true;
      for (int i = 0; i < board.length; i++) {
        board[i] = nextBoard[i];
      }
      status = isAutoMove
          ? 'Tiempo agotado. Jugando automático...'
          : 'Enviando jugada...';
    });

    SocketService.sendMove({
      'gameId': widget.gameId,
      'playerId': widget.user.id,
      'moveData': {
        'index': index,
        'symbol': symbol,
        'autoMove': isAutoMove,
      },
      'notation': '$symbol@$index',
      'boardState': nextBoard,
      'playState': nextPlayState,
    });
  }

  String _playerNameById(String userId) {
    final player = orderedPlayers.cast<Map<String, dynamic>>().firstWhere(
      (p) => (p['userId'] ?? '').toString() == userId,
      orElse: () => <String, dynamic>{},
    );

    if (userId == widget.user.id) return 'Tú';

    final username = (player['username'] ?? '').toString();
    return username.isEmpty ? 'Jugador' : username;
  }

  String _playerNameBySymbol(String symbol) {
    final entry = playerSymbols.entries.firstWhere(
      (e) => e.value == symbol,
      orElse: () => const MapEntry('', ''),
    );

    if (entry.key.isEmpty) return 'Jugador';
    return _playerNameById(entry.key);
  }

  Color _symbolColor(String symbol) {
    switch (symbol) {
      case 'A':
        return Colors.indigo;
      case 'B':
        return Colors.green;
      case 'C':
        return Colors.orange;
      case 'D':
        return Colors.purple;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  void dispose() {
    turnTimer?.cancel();
    chatCtrl.dispose();
    chatScrollCtrl.dispose();
    SocketService.offListenerMove();
    SocketService.offMoveError();
    SocketService.offAllPlayersReady();
    SocketService.offReceiveGameMessage();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final winner = _winner(board);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Demo 4 jugadores'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.maxWidth >= 900;
            final horizontalPadding = isTablet ? 24.w : 16.w;
            final boardSize = isTablet
                ? (constraints.maxWidth * 0.42).clamp(320.0, 520.0)
                : (constraints.maxWidth - (horizontalPadding * 2)).clamp(260.0, 430.0);

return Stack(
  children: [
    SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        14.h,
        horizontalPadding,
        120.h,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildPlayerPanel(orderedPlayers.isNotEmpty ? orderedPlayers[0] : null)),
              SizedBox(width: 10.w),
              Expanded(child: _buildPlayerPanel(orderedPlayers.length > 1 ? orderedPlayers[1] : null)),
            ],
          ),
          SizedBox(height: 2.h),
          _buildStatusCard(context),
          SizedBox(height: 2.h),
          Center(
            child: SizedBox(
              width: boardSize.toDouble(),
              height: boardSize.toDouble(),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: boardLength,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 5.w,
                  crossAxisSpacing: 5.w,
                ),
                itemBuilder: (_, index) => _buildBoardCell(index, winner),
              ),
            ),
          ),
          SizedBox(height: 2.h),
          Row(
            children: [
              Expanded(child: _buildPlayerPanel(orderedPlayers.length > 2 ? orderedPlayers[2] : null)),
              SizedBox(width: 10.w),
              Expanded(child: _buildPlayerPanel(orderedPlayers.length > 3 ? orderedPlayers[3] : null)),
            ],
          ),
        ],
      ),
    ),
    Positioned(
      left: 12.w,
      right: 12.w,
      bottom: 12.h,
      child: _buildChatBottomSheet(),
    ),
  ],
);       },
        ),
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(4.w),
        child: Column(
          children: [
            Text(
              status,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.sp,
                  ),
            ),
            SizedBox(height: 2.h),
            Text(
              'Cada jugador ocupa una casilla por turno. Gana quien complete una línea de 4.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8.sp,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerPanel(Map<String, dynamic>? player) {
    if (player == null || player.isEmpty) {
      return Container(
        height: 80.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.r),
          color: Colors.grey.withOpacity(0.08),
          border: Border.all(color: Colors.black12),
        ),
      );
    }

    final userId = (player['userId'] ?? '').toString();
    final baseName = userId == widget.user.id
        ? 'Tú'
        : ((player['username'] ?? '').toString().isEmpty
            ? 'Jugador'
            : (player['username'] ?? '').toString());
    final symbol = playerSymbols[userId] ?? '?';
    final username = '$baseName ($symbol)';  
    final active = userId == currentTurnPlayerId && _winner(board) == null && !_isBoardFull();
    final color = _symbolColor(symbol);
    final timeLeft = playerTimes[userId] ?? defaultTurnSeconds;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: active ? color : Colors.black12,
          width: active ? 1.6 : 1,
        ),
        color: active ? color.withOpacity(0.10) : Colors.grey.withOpacity(0.08),
        boxShadow: [
          BoxShadow(
            color: active ? color.withOpacity(0.12) : Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18.r,
                backgroundColor: color.withOpacity(0.15),
                child: Text(
                  symbol,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 16.sp,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  active ? 'En turno' : 'En espera',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: active ? color : Colors.black54,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14.r),
                  color: color.withOpacity(active ? 0.15 : 0.08),
                ),
                child: Text(
                  '$timeLeft s',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBoardCell(int index, String? winner) {
    final symbol = board[index];
    final disabled = winner != null || movePending || symbol.isNotEmpty || !isMyTurn;
    final cellColor = symbol.isEmpty ? Colors.indigo.withOpacity(0.07) : _symbolColor(symbol).withOpacity(0.14);
    final borderColor = symbol.isEmpty ? Colors.indigo.withOpacity(0.22) : _symbolColor(symbol).withOpacity(0.28);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18.r),
        onTap: disabled ? null : () => _play(index),
        child: Ink(
          decoration: BoxDecoration(
            color: cellColor,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: borderColor),
          ),
          child: Center(
            child: FittedBox(
              child: Text(
                symbol,
                style: TextStyle(
                  fontSize: 34.sp,
                  fontWeight: FontWeight.w900,
                  color: symbol.isEmpty ? Colors.transparent : _symbolColor(symbol),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

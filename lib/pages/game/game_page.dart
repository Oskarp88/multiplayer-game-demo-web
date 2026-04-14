import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:multiplayer_demo/core/api_service.dart';
import 'package:multiplayer_demo/core/socket_service.dart';
import 'package:multiplayer_demo/models/message_model.dart';
import 'package:multiplayer_demo/models/user_model.dart';

class GamePage extends StatefulWidget {
  final String accessToken;
  final UserModel user;
  final String rivalUserId;
  final String rivalName;
  final String gameId;
  final String currentTurnPlayerId;
  final List<Map<String, dynamic>> players;

  const GamePage({
    super.key,
    required this.accessToken,
    required this.user,
    required this.rivalUserId,
    required this.rivalName,
    required this.gameId,
    required this.currentTurnPlayerId,
    required this.players,
  });

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  static const int defaultTurnSeconds = 20;

  final List<String> board = List.filled(9, '');
  final TextEditingController chatCtrl = TextEditingController();
  final ScrollController chatScrollCtrl = ScrollController();
  final List<MessageModel> chatMessages = [];

  Timer? turnTimer;

  String currentTurnPlayerId = '';
  String status = 'Esperando inicio...';
  bool movePending = false;
  bool sending = false;
  bool chatExpanded = false;

  int myTimeLeft = defaultTurnSeconds;
  int rivalTimeLeft = defaultTurnSeconds;

  late String mySymbol;
  late String rivalSymbol;

  bool get isMyTurn => currentTurnPlayerId == widget.user.id;

  @override
  void initState() {
    super.initState();

    currentTurnPlayerId = widget.currentTurnPlayerId;
    mySymbol = _resolveMySymbol();
    rivalSymbol = mySymbol == 'X' ? 'O' : 'X';

    _bindSocketEvents();
    _loadMessages();

    SocketService.playerReady(
      gameId: widget.gameId,
      playerId: widget.user.id,
      time: defaultTurnSeconds,
    );

    _syncTimersForCurrentTurn(resetActive: true);
    _refreshStatus();
    _startTurnTimer();
  }

  String _resolveMySymbol() {
    if (widget.players.isEmpty) return 'X';

    final myIndex = widget.players.indexWhere(
      (p) => (p['userId'] ?? '').toString() == widget.user.id,
    );

    if (myIndex <= 0) return 'X';
    return 'O';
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

    SocketService.onNewMessage((data) {
      if (!mounted) return;

      debugPrint('new_message recibido: $data');

      final messageJson = Map<String, dynamic>.from(data['message'] ?? {});
      final incoming = MessageModel.fromJson(messageJson);

      final exists = chatMessages.any((m) => m.id == incoming.id);
      if (exists) return;

      setState(() {
        chatMessages.add(incoming);
        chatExpanded = true;
      });

      _scrollChatToBottom();
    });
  }

  void _syncTimersForCurrentTurn({required bool resetActive}) {
    if (isMyTurn) {
      rivalTimeLeft = defaultTurnSeconds;
      if (resetActive || myTimeLeft <= 0 || myTimeLeft > defaultTurnSeconds) {
        myTimeLeft = defaultTurnSeconds;
      }
    } else {
      myTimeLeft = defaultTurnSeconds;
      if (resetActive || rivalTimeLeft <= 0 || rivalTimeLeft > defaultTurnSeconds) {
        rivalTimeLeft = defaultTurnSeconds;
      }
    }
  }

  void _startTurnTimer() {
    turnTimer?.cancel();

    if (_winner(board) != null) return;

    turnTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      setState(() {
        if (isMyTurn) {
          if (myTimeLeft > 0) {
            myTimeLeft--;
          }

          if (myTimeLeft == 0 && !movePending) {
            _autoPlay();
          }
        } else {
          if (rivalTimeLeft > 0) {
            rivalTimeLeft--;
          }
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
    final winner = _winner(board);

    if (winner == 'draw') {
      status = 'Empate';
      turnTimer?.cancel();
      return;
    }

    if (winner != null) {
      status = winner == mySymbol ? 'Ganaste' : 'Ganó ${widget.rivalName}';
      turnTimer?.cancel();
      return;
    }

    status = isMyTurn ? 'Tu turno ($mySymbol)' : 'Turno de ${widget.rivalName} ($rivalSymbol)';
  }

  void _play(int index, {bool isAutoMove = false}) {
    if (!isMyTurn) return;
    if (movePending) return;
    if (board[index].isNotEmpty) return;

    final winner = _winner(board);
    if (winner != null) return;

    final nextBoard = List<String>.from(board);
    nextBoard[index] = mySymbol;

    final result = _winner(nextBoard);
    final nextPlayState = result == null ? 'playing' : 'finished';

    setState(() {
      movePending = true;
      for (int i = 0; i < board.length; i++) {
        board[i] = nextBoard[i];
      }
      status = isAutoMove
          ? 'Tiempo agotado. Jugando automático...'
          : result == null
              ? 'Enviando jugada...'
              : (result == 'draw' ? 'Empate' : 'Ganó $result');
    });

    SocketService.sendMove({
      'gameId': widget.gameId,
      'playerId': widget.user.id,
      'moveData': {
        'index': index,
        'symbol': mySymbol,
        'autoMove': isAutoMove,
      },
      'notation': '$mySymbol@$index',
      'boardState': nextBoard,
      'playState': nextPlayState,
    });
  }

  String? _winner(List<String> b) {
    const wins = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];

    for (final w in wins) {
      final a = b[w[0]];
      if (a.isNotEmpty && a == b[w[1]] && a == b[w[2]]) return a;
    }

    if (b.every((e) => e.isNotEmpty)) return 'draw';
    return null;
  }

  Future<void> _loadMessages() async {
    try {
      final rawMessages = await ApiService.getConversation(
        accessToken: widget.accessToken,
        otherUserId: widget.rivalUserId,
        myUserId: widget.user.id,
      );

      final parsed = rawMessages.map((item) => MessageModel.fromJson(item)).toList();

      if (!mounted) return;

      setState(() {
        chatMessages
          ..clear()
          ..addAll(parsed);
      });

      _scrollChatToBottom();
    } catch (e) {
      debugPrint('Error cargando mensajes: $e');
    }
  }

  Future<void> _sendChat() async {
    final text = chatCtrl.text.trim();
    if (text.isEmpty || sending) return;

    setState(() => sending = true);

    try {
      debugPrint('Enviando chat a ${widget.rivalUserId}: $text');

      final data = await ApiService.sendMessage(
        accessToken: widget.accessToken,
        to: widget.rivalUserId,
        content: text,
      );

      final messageJson = Map<String, dynamic>.from(data['message'] ?? {});

      if (!mounted) return;

      setState(() {
        chatMessages.add(MessageModel.fromJson(messageJson));
        chatCtrl.clear();
        chatExpanded = true;
      });

      _scrollChatToBottom();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mensaje enviado')),
      );
    } catch (e) {
      debugPrint('Error enviando chat: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo enviar el mensaje: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => sending = false);
      }
    }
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
    if (!chatExpanded) return;
    _scrollChatToBottom();
  }

  @override
  void dispose() {
    turnTimer?.cancel();
    chatCtrl.dispose();
    chatScrollCtrl.dispose();
    SocketService.offListenerMove();
    SocketService.offMoveError();
    SocketService.offAllPlayersReady();
    SocketService.offNewMessage();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final winner = _winner(board);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          'Partida vs ${widget.rivalName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: _loadMessages,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.maxWidth >= 900;
            final horizontalPadding = isTablet ? 24.w : 16.w;
            final boardSize = isTablet
                ? (constraints.maxWidth * 0.48).clamp(320.0, 520.0)
                : (constraints.maxWidth - (horizontalPadding * 2)).clamp(260.0, 430.0);

            final gameContent = SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                12.h,
                horizontalPadding,
                isTablet ? 16.h : 110.h,
              ),
              child: Column(
                children: [
                  _buildPlayerPanel(
                    title: widget.rivalName,
                    subtitle: 'Rival · $rivalSymbol',
                    timeLeft: rivalTimeLeft,
                    isActive: !isMyTurn && winner == null,
                    alignTop: true,
                  ),
                  SizedBox(height: 10.h),
                  _buildCenterStatusCard(context),
                  SizedBox(height: 10.h),
                  Center(
                    child: SizedBox(
                      width: boardSize.toDouble(),
                      height: boardSize.toDouble(),
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 9,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 5.w,
                          crossAxisSpacing: 5.w,
                        ),
                        itemBuilder: (_, index) => _buildBoardCell(index, winner),
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  _buildPlayerPanel(
                    title: 'Tú',
                    subtitle: '${widget.user.username} · $mySymbol',
                    timeLeft: myTimeLeft,
                    isActive: isMyTurn && winner == null,
                    alignTop: false,
                  ),
                  SizedBox(height: 14.h),
                ],
              ),
            );

            if (isTablet) {
              return Padding(
                padding: EdgeInsets.all(18.w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: gameContent),
                    SizedBox(width: 18.w),
                    Expanded(
                      flex: 4,
                      child: SizedBox(
                        height: constraints.maxHeight - 24.h,
                        child: _buildChatCard(alwaysExpanded: true),
                      ),
                    ),
                  ],
                ),
              );
            }

            return Stack(
              children: [
                gameContent,
                Positioned(
                  left: 12.w,
                  right: 12.w,
                  bottom: 12.h,
                  child: _buildChatBottomSheet(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlayerPanel({
    required String title,
    required String subtitle,
    required int timeLeft,
    required bool isActive,
    required bool alignTop,
  }) {
    final color = isActive ? Colors.indigo : Colors.grey;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: isActive ? Colors.indigo : Colors.black12,
          width: isActive ? 1.6 : 1,
        ),
        color: isActive ? Colors.indigo.withOpacity(0.08) : Colors.grey.withOpacity(0.08),
        boxShadow: [
          BoxShadow(
            color: isActive ? Colors.indigo.withOpacity(0.10) : Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46.w,
            height: 46.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.14),
            ),
            child: Icon(
              alignTop ? Icons.person_outline : Icons.person,
              color: color,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.r),
              color: color.withOpacity(isActive ? 0.15 : 0.08),
              border: Border.all(color: color.withOpacity(0.25)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$timeLeft s',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  isActive ? 'En turno' : 'En espera',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenterStatusCard(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
        child: Column(
          children: [
            Text(
              status,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp
                  ),
            ),
            SizedBox(height: 3.h),
            Text(
              isMyTurn ? 'Toca mover ahora' : 'Espera la jugada del rival',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.sp,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBoardCell(int index, String? winner) {
    final symbol = board[index];
    final disabled = winner != null || movePending || symbol.isNotEmpty || !isMyTurn;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: disabled ? null : () => _play(index),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.indigo.withOpacity(0.07),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: Colors.indigo.withOpacity(0.22)),
          ),
          child: Center(
            child: FittedBox(
              child: Text(
                symbol,
                style: TextStyle(
                  fontSize: 52.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatBottomSheet() {
    final collapsedHeight = 72.h;
    final expandedHeight = 0.50.sh.clamp(330.0, 460.0);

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
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
              child: Row(
                children: [
                  Container(
                    width: 30.w,
                    height: 30.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.indigo.withOpacity(0.10),
                    ),
                    child: const Icon(Icons.chat_bubble_outline),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chat de partida',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          alwaysExpanded
                              ? 'Escribe o revisa mensajes con ${widget.rivalName}'
                              : 'Toca para abrir el chat',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.sp,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _loadMessages,
                    icon: const Icon(Icons.refresh),
                  ),
                  AnimatedRotation(
                    turns: alwaysExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 240),
                    child: const Icon(Icons.keyboard_arrow_up_rounded),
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
                      child: Padding(
                        padding: EdgeInsets.all(20.w),
                        child: Text(
                          'Aún no hay mensajes. Escribe el primero.',
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: Colors.black54,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: chatScrollCtrl,
                      padding: EdgeInsets.all(12.w),
                      itemCount: chatMessages.length,
                      itemBuilder: (_, index) {
                        final m = chatMessages[index];
                        final mine = m.from == widget.user.id;

                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: 0.72.sw),
                            margin: EdgeInsets.only(bottom: 8.h),
                            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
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
                                  mine ? 'Tú' : widget.rivalName,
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
                        onSubmitted: (_) => _sendChat(),
                        decoration: InputDecoration(
                          hintText: 'Escribe un mensaje...',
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
                        onPressed: sending ? null : _sendChat,
                        icon: sending
                            ? SizedBox(
                                width: 16.w,
                                height: 16.w,
                                child: const CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.send_rounded),
                        label: Text(sending ? 'Enviando' : 'Enviar'),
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
}

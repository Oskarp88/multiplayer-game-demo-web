import 'package:flutter/material.dart';
import 'package:multiplayer_demo/core/socket_service.dart';
import 'package:multiplayer_demo/models/user_model.dart';
import 'package:multiplayer_demo/pages/game/game_page.dart';
import 'package:multiplayer_demo/pages/game/game_page_4players.dart';

class MatchmakingPage extends StatefulWidget {
  final String accessToken;
  final UserModel user;
  final int maxPlayers;

  const MatchmakingPage({
    super.key,
    required this.accessToken,
    required this.user,
    this.maxPlayers = 2,
  });

  @override
  State<MatchmakingPage> createState() => _MatchmakingPageState();
}

class _MatchmakingPageState extends State<MatchmakingPage> {
  bool searching = false;
  String error = '';

  // Preferencias seleccionables
  int selectedTurnDuration = 20;

  // En este demo quedan fijos, para que el comprador luego los adapte
  final String gameType = 'tic-tac-toe';
  final String matchMode = 'public';

  final List<int> turnOptions = [10, 20, 30, 60];

  @override
  void initState() {
    super.initState();

    SocketService.onMatchFound((data) {
        print('matchFound recibido: $data');
        if (!mounted) return;

        final matchMaxPlayers = (data['maxPlayers'] ?? widget.maxPlayers) as int;

        if (matchMaxPlayers == 4) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => GamePage4Players(
                accessToken: widget.accessToken,
                user: widget.user,
                gameId: (data['gameId'] ?? '').toString(),
                currentTurnPlayerId: (data['currentTurnPlayerId'] ?? '').toString(),
                players: List<Map<String, dynamic>>.from(data['players'] ?? []),
              ),
            ),
          );
        } else {
          final rivalUserId = _getOpponentId(data);
          final rivalName = _getOpponentName(data);

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => GamePage(
                accessToken: widget.accessToken,
                user: widget.user,
                rivalUserId: rivalUserId,
                rivalName: rivalName,
                gameId: (data['gameId'] ?? '').toString(),
                currentTurnPlayerId: (data['currentTurnPlayerId'] ?? '').toString(),
                players: List<Map<String, dynamic>>.from(data['players'] ?? []),
              ),
            ),
          );
        }
      });
    SocketService.onMatchError((data) {
      if (!mounted) return;

      setState(() {
        searching = false;
        error = (data['message'] ?? 'Error buscando rival').toString();
      });
    });
  }
  
  Future<void> _startSearch() async {
    print('Buscando con userId=${widget.user.id}, turno=$selectedTurnDuration');
    setState(() {
      searching = true;
      error = '';
    });

    try {
      await SocketService.connect(
        userId: widget.user.id,
        name: widget.user.name,
        lastName: widget.user.lastName,
        username: widget.user.username,
      );

      SocketService.findMatch({
        'id': widget.user.id,
        'username': widget.user.username.isNotEmpty
            ? widget.user.username
            : widget.user.name,
        'photo': widget.user.photo,
        'gameType': 'tic-tac-toe',
        'maxPlayers': widget.maxPlayers,
        'minPlayers': widget.maxPlayers,
        'turnDuration': selectedTurnDuration,
        'matchMode': 'public',
        'playState': 'waiting',
        'boardState': List.filled(9, null),
      });
    } catch (e) {
      setState(() {
        searching = false;
        error = 'No se pudo conectar al servidor en tiempo real.';
      });
    }
  }
    void _cancelSearch() {
      SocketService.cancelMatch(widget.user.id);

      setState(() {
        searching = false;
      });
    }

  String _getOpponentId(dynamic data) {
    final players = List<Map<String, dynamic>>.from(data['players'] ?? []);
    final opponent = players.firstWhere(
      (p) => (p['userId'] ?? '').toString() != widget.user.id,
      orElse: () => <String, dynamic>{},
    );
    return (opponent['userId'] ?? '').toString();
  }

  String _getOpponentName(dynamic data) {
    final players = List<Map<String, dynamic>>.from(data['players'] ?? []);
    final opponent = players.firstWhere(
      (p) => (p['userId'] ?? '').toString() != widget.user.id,
      orElse: () => <String, dynamic>{},
    );
    final username = (opponent['username'] ?? '').toString();
    return username.isEmpty ? 'Rival' : username;
  }

  @override
  void dispose() {
    SocketService.offMatchFound();
    SocketService.offMatchError();
    super.dispose();
  }

  Widget _buildPreferencesView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.sports_esports, size: 56),
        const SizedBox(height: 16),
        const Text(
          'Configurar búsqueda',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Este demo usa Tic-Tac-Toe en modo público. Antes de buscar rival, elige el tiempo por turno.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),

        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Tiempo por turno',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),

        DropdownButtonFormField<int>(
          value: selectedTurnDuration,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Selecciona el tiempo',
          ),
          items: turnOptions.map((seconds) {
            return DropdownMenuItem<int>(
              value: seconds,
              child: Text('$seconds segundos por jugada'),
            );
          }).toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() {
              selectedTurnDuration = value;
            });
          },
        ),

        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Cada jugador tendrá $selectedTurnDuration segundos para hacer su movimiento. '
            'Este tiempo es por turno, no tiempo global de toda la partida.',
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _startSearch,
            icon: const Icon(Icons.search),
            label: const Text('Buscar rival'),
          ),
        ),

        if (error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            error,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
        ],
      ],
    );
  }

  Widget _buildSearchingView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 56,
          height: 56,
          child: CircularProgressIndicator(strokeWidth: 4),
        ),
        const SizedBox(height: 20),
        const Text(
          'Buscando rival...',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Modo público • Tic-Tac-Toe • $selectedTurnDuration segundos por turno',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _cancelSearch,
            icon: const Icon(Icons.close),
            label: const Text('Cancelar búsqueda'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Buscando partida de ${widget.maxPlayers} jugadores'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: searching
                    ? _buildSearchingView()
                    : _buildPreferencesView(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:multiplayer_demo/core/local_storage_service.dart';
import 'package:multiplayer_demo/core/socket_service.dart';
import 'package:multiplayer_demo/models/user_model.dart';
import 'package:multiplayer_demo/pages/auth/auth_gateway_page.dart';
import 'package:multiplayer_demo/pages/matchmaking/matchmaking_page.dart';
import 'package:multiplayer_demo/widgets/menu_card.dart';

class HomePage extends StatelessWidget {
  final String accessToken;
  final UserModel user;

  const HomePage({
    super.key,
    required this.accessToken,
    required this.user,
  });

  Future<void> _logout(BuildContext context) async {
    await LocalStorageService.clearSession();
    SocketService.disconnect();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthGatewayPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = user.name.isEmpty ? 'Jugador' : user.name;

    return Scaffold(
      appBar: AppBar(
        title: Text('Home - $displayName'),
        actions: [
          IconButton(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jugador actual',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SizedBox(height: 8.h),
                    Text('Nombre: $displayName'),
                    Text('Username: ${user.username}'),
                    Text('User ID: ${user.id}'),
                    Text('Victorias: ${user.totalWins}'),
                    Text('Partidas: ${user.totalMatches}'),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: [
                  MenuCard(
                    icon: Icons.person_search,
                    title: 'Buscar rival 2P',
                    subtitle: 'Prueba matchmaking de 2 jugadores',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MatchmakingPage(
                            accessToken: accessToken,
                            user: user,
                            maxPlayers: 2,
                          ),
                        ),
                      );
                    },
                  ),
                  MenuCard(
                    icon: Icons.groups_2,
                    title: 'Buscar rival 4P',
                    subtitle: 'Prueba matchmaking de 4 jugadores',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MatchmakingPage(
                            accessToken: accessToken,
                            user: user,
                            maxPlayers: 4,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
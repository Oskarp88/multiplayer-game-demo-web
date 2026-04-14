import 'package:flutter/material.dart';
import 'package:multiplayer_demo/core/local_storage_service.dart';
import 'package:multiplayer_demo/core/socket_service.dart';
import 'package:multiplayer_demo/pages/auth/auth_gateway_page.dart';
import 'package:multiplayer_demo/pages/home/home_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    final token = await LocalStorageService.getAccessToken();
    final user = await LocalStorageService.getUser();

    await Future.delayed(const Duration(milliseconds: 600));

    if (token != null && user != null) {
      try {
        await SocketService.connect(
          userId: user.id,
          name: user.name,
          lastName: user.lastName,
          username: user.username,
        );
      } catch (e) {
        print('Error reconectando socket en splash: $e');
      }
    }

    if (!mounted) return;

    if (token != null && user != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomePage(
            accessToken: token,
            user: user,
          ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const AuthGatewayPage(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sports_esports_rounded, size: 72),
            SizedBox(height: 16),
            Text('Cargando demo multiplayer...'),
          ],
        ),
      ),
    );
  }
}
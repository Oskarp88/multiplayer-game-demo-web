import 'package:flutter/material.dart';
import 'package:multiplayer_demo/core/api_service.dart';
import 'package:multiplayer_demo/core/local_storage_service.dart';
import 'package:multiplayer_demo/core/socket_service.dart';
import 'package:multiplayer_demo/models/user_model.dart';
import 'package:multiplayer_demo/pages/home/home_page.dart';
import 'package:multiplayer_demo/widgets/auth/auth_form_shell.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailCtrl = TextEditingController(text: 'oscar@test.com');
  final passwordCtrl = TextEditingController(text: '123456');

  bool loading = false;
  String error = '';

  Future<void> _submit() async {
    setState(() {
      loading = true;
      error = '';
    });

      try {
        final data = await ApiService.login(
          email: emailCtrl.text,
          password: passwordCtrl.text,
        );

        final token = (data['accessToken'] ?? data['token'] ?? '').toString();
        final user = UserModel.fromJson(data['user'] ?? {});

        if (token.isEmpty || user.id.isEmpty) {
          throw Exception('La respuesta del login no trajo token o userId');
        }

        await LocalStorageService.saveSession(
          accessToken: token,
          user: user,
        );

        await SocketService.connect(
          userId: user.id,
          name: user.name,
          lastName: user.lastName,
          username: user.username,
        );

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => HomePage(
              accessToken: token,
              user: user,
            ),
          ),
          (_) => false,
        );
      } catch (e) {
        setState(() {
          error = e.toString().replaceFirst('Exception: ', '');
        });
      } finally {
        if (mounted) {
          setState(() {
            loading = false;
      });
    }
  }
}
  @override
  void dispose() {
    emailCtrl.dispose();
    passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormShell(
      title: 'Entrar',
      subtitle: 'Accede y prueba el flujo del backend en vivo.',
      children: [
        TextField(
          controller: emailCtrl,
          decoration: const InputDecoration(
            labelText: 'Email',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: passwordCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: loading ? null : _submit,
            child: Text(loading ? 'Entrando...' : 'Login'),
          ),
        ),
        if (error.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            error,
            style: const TextStyle(color: Colors.red),
          ),
        ],
      ],
    );
  }
}
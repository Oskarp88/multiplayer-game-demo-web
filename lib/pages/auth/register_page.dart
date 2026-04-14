import 'package:flutter/material.dart';
import 'package:multiplayer_demo/core/api_service.dart';
import 'package:multiplayer_demo/widgets/auth/auth_form_shell.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nameCtrl = TextEditingController();
  final usernameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passwordCtrl = TextEditingController();

  bool loading = false;
  String message = '';
  String error = '';

  Future<void> _submit() async {
    setState(() {
      loading = true;
      message = '';
      error = '';
    });

    try {
      await ApiService.register(
        name: nameCtrl.text,
        username: usernameCtrl.text,
        email: emailCtrl.text,
        password: passwordCtrl.text,
      );

      setState(() {
        message = 'Usuario creado. Ya puedes iniciar sesión.';
      });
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
    nameCtrl.dispose();
    usernameCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormShell(
      title: 'Registro',
      subtitle: 'Crea jugadores para probar partidas 1 vs 1 o luego 4 jugadores.',
      children: [
        TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: usernameCtrl,
          decoration: const InputDecoration(
            labelText: 'Username',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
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
            child: Text(loading ? 'Registrando...' : 'Crear cuenta'),
          ),
        ),
        if (message.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(color: Colors.green),
          ),
        ],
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
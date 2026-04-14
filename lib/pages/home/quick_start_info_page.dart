import 'package:flutter/material.dart';

class QuickStartInfoPage extends StatelessWidget {
  const QuickStartInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Abrir demo de juego')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Este demo está pensado para integrarse con tu backend real. '
                  'La forma comercial más fuerte es: login, register, buscar rival, entrar a sala, '
                  'jugar con reloj por turno y enviar mensajes dentro de la partida.',
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Volver al home'),
            ),
          ],
        ),
      ),
    );
  }
}
   

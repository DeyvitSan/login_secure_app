import 'package:flutter/material.dart';
import '../services/fcm_topic_service.dart';
import 'login_screen.dart';
import '../services/auth_service.dart';
import '../main.dart';
import '../services/fcm_topic_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // El método de logout manual que te dio Claude
  Future<void> _logout() async {
    await FcmTopicService.desuscribirUsuario();  // ⬅️ ANTES
    await AuthService.logout();

    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),
      appBar: AppBar(
        title: const Text('Dashboard Principal'),
        backgroundColor: const Color(0xFF152233),
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              color: Color(0xFF00C896),
              size: 80,
            ),
            const SizedBox(height: 24),
            const Text(
              '¡Sesión Iniciada con Éxito!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Deja la app quieta para probar el auto-cierre,\no pícale al botón para salir ya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withOpacity(0.6)),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout, color: Colors.white),
              label: const Text('Cerrar sesión manual'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
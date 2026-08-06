import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';

import 'screens/login_screen.dart';
import 'screens/wipe_demo_screen.dart';
import 'screens/pinning_demo_screen.dart';
import 'services/auth_service.dart';
import 'services/secure_storage_service.dart';
import 'services/fcm_topic_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ── 1. Handler de background (fuera de cualquier clase) ──
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final action = message.data['action'];
  debugPrint('[FCM-BG] action recibido: $action');

  if (action == 'WIPE_REMOTE') {
    // ⬇️ FIX: ahora sí esperamos a que termine el borrado
    await SecureStorageService.wipeAll();
    debugPrint('[FCM-BG] Wipe remoto ejecutado correctamente.');
  }
}

// ── 2. Main ──
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // ⬇️ FIX: todo el bloque de FCM protegido para que nunca tumbe el arranque
  try {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('[FCM] Permiso: ${settings.authorizationStatus}');

    // Canal global: todos los dispositivos (wipe masivo de emergencia)
    await FcmTopicService.suscribirGlobal();

    // Canal individual: solo si ya hay sesión guardada
    await FcmTopicService.restaurarSuscripcion();

    // El token ya no se necesita para operar, solo queda como
    // referencia de diagnóstico.
    final token = await FirebaseMessaging.instance.getToken();
    debugPrint('[FCM] Token (solo diagnóstico): $token');
  } catch (e) {
    debugPrint('[FCM] Error al inicializar messaging: $e');
  } catch (e) {
    debugPrint('[FCM] Error al inicializar messaging: $e');
  }

  // Foreground
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    final action = message.data['action'];
    debugPrint('[FCM-FG] action recibido: $action');

    if (action == 'WIPE_REMOTE') {
      await SecureStorageService.wipeAll();
      WipeDemoScreenState.instance?.refreshFromWipe();
      debugPrint('[FCM-FG] Wipe remoto ejecutado correctamente.');
    }
  });

  // Cuando el usuario toca la notificación y la app estaba cerrada
  FirebaseMessaging.instance.getInitialMessage().then((message) async {
    if (message?.data['action'] == 'WIPE_REMOTE') {
      await SecureStorageService.wipeAll();
    }
  });

  runApp(const MyApp());
}

// ── 3. App ──
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return InactivityWrapper(
      child: MaterialApp(
        title: 'App Segura / MoniGuard',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        home: const LoginScreen(),
        routes: {
          '/wipe': (_) => const WipeDemoScreen(),
          '/pinning': (_) => const PinningDemoScreen(),
          '/login': (_) => const LoginScreen(),
        },
      ),
    );
  }
}

// ── 4. Hub para navegar entre las prácticas ──
class SecurityHubScreen extends StatelessWidget {
  const SecurityHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prácticas de Seguridad')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _tile(context, Icons.delete_forever, 'Wipe Remoto (FCM)', '/wipe'),
          _tile(context, Icons.verified_user, 'HTTPS Pinning (C3)', '/pinning'),
          _tile(context, Icons.login, 'Login', '/login'),
        ],
      ),
    );
  }

  Widget _tile(BuildContext ctx, IconData icon, String title, String route) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.pushNamed(ctx, route),
      ),
    );
  }
}

// ── 5. Inactividad (intacto) ──
class InactivityWrapper extends StatefulWidget {
  final Widget child;
  const InactivityWrapper({super.key, required this.child});

  @override
  State<InactivityWrapper> createState() => _InactivityWrapperState();
}

class _InactivityWrapperState extends State<InactivityWrapper> {
  Timer? _inactivityTimer;
  Duration _inactivityDuration = const Duration(seconds: 60);

  @override
  void initState() {
    super.initState();
    _loadInactivityDuration();
  }

  Future<void> _loadInactivityDuration() async {
    final minutes = await AuthService.getInactivityMinutes();
    if (!mounted) return;
    setState(() {
      _inactivityDuration = Duration(minutes: minutes);
      _inactivityDuration = const Duration(seconds: 30); // pruebas
    });
    final loggedIn = await AuthService.isLoggedIn();
    if (loggedIn) _resetTimer();
  }

  void _resetTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(_inactivityDuration, _handleTimeout);
  }

  Future<void> _handleTimeout() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!loggedIn) return;

    await AuthService.logout();

    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = navigatorKey.currentContext;
      if (ctx != null) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          const SnackBar(
            content: Text('Sesión cerrada por inactividad.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) async {
        final loggedIn = await AuthService.isLoggedIn();
        if (loggedIn) _resetTimer();
      },
      child: widget.child,
    );
  }
}
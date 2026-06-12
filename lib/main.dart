import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';

// Asegúrate de que las rutas a tus carpetas sean correctas
import 'screens/login_screen.dart';
import 'screens/wipe_demo_screen.dart';
import 'services/auth_service.dart';
import 'services/secure_storage_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ── 1. Handlers de Firebase (Deben ir afuera de cualquier clase) ──
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  _processWipePayload(message);
}

void _processWipePayload(RemoteMessage message) {
  final action = message.data['action'];
  if (action == 'WIPE_REMOTE') {
    SecureStorageService.wipeAll();
    // En background no se puede tocar UI; el deleteAll basta.
  }
}

// ── 2. Función Main (Fusionada con async y Firebase) ──
Future<void> main() async {
  // Obligatorio cuando el main es async (para Firebase)
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Configurar el listener para segundo plano (app cerrada o minimizada)
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Obtener Token único del dispositivo (este es el que usarás para mandarte la notificación)
  final token = await FirebaseMessaging.instance.getToken();
  debugPrint('FCM Token (Cópialo para probar): $token');

  // Configurar el listener para primer plano (app abierta)
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    final action = message.data['action'];
    if (action == 'WIPE_REMOTE') {
      await SecureStorageService.wipeAll();
      // Si la pantalla de demo está montada, refresca la UI al instante
      WipeDemoScreenState.instance?.refreshFromWipe();
    }
  });

  runApp(const MyApp());
}

// ── 3. Estructura de tu App (Mantiene tu Wrapper) ──
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return InactivityWrapper(
      child: MaterialApp(
        title: 'App Segura / MoniGuard',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        // OJO AQUÍ: Temporalmente ponemos la pantalla de WipeDemoScreen como inicial
        // para que le muestres la práctica al profe rápido.
        // Luego la regresas a const LoginScreen().
        home: const WipeDemoScreen(),
      ),
    );
  }
}

// ── 4. Tu Widget de Inactividad Intacto ──
class InactivityWrapper extends StatefulWidget {
  final Widget child;
  const InactivityWrapper({super.key, required this.child});

  @override
  State<InactivityWrapper> createState() => _InactivityWrapperState();
}

class _InactivityWrapperState extends State<InactivityWrapper> {
  Timer? _inactivityTimer;
  Duration _inactivityDuration = const Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    _loadInactivityDuration();
  }

  Future<void> _loadInactivityDuration() async {
    final minutes = await AuthService.getInactivityMinutes();
    setState(() {
      _inactivityDuration = Duration(minutes: minutes);
      // ⬇️ Sobrescribimos a 30s para pruebas rápidas
      _inactivityDuration = const Duration(seconds: 30);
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
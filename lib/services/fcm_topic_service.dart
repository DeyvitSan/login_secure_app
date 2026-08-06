import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'auth_service.dart';

/// Gestiona la suscripción a topics de FCM por usuario.
///
/// En lugar de registrar tokens individuales (que obligan a buscarlos
/// manualmente y a mantener un backend), cada dispositivo se suscribe
/// automáticamente al topic derivado del ID del usuario autenticado.
/// Así el wipe remoto se dirige a un usuario concreto sin conocer su token.
class FcmTopicService {
  static const String _prefijo = 'wipe_user_';

  static const String topicGlobal = 'wipe_all_devices';

  /// FCM solo admite [a-zA-Z0-9-_.~%] en los nombres de topic.
  /// Un correo como "admin@secure.com" rompe la suscripción,
  /// así que reemplazamos todo carácter no permitido por "_".
  static String sanitizar(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-zA-Z0-9\-_.~%]'), '_');
  }

  static String topicParaUsuario(String userId) =>
      '$_prefijo${sanitizar(userId)}';

  /// Llamar DESPUÉS de un login exitoso.
  static Future<void> suscribirUsuario(String userId) async {
    final topic = topicParaUsuario(userId);
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      await AuthService.saveTopicActual(topic);
      debugPrint('[FCM] ✅ Suscrito al topic: $topic');
    } catch (e) {
      debugPrint('[FCM] ❌ Error al suscribir a $topic: $e');
    }
  }

  /// Llamar ANTES de cerrar sesión, para que el dispositivo
  /// deje de recibir órdenes dirigidas al usuario anterior.
  static Future<void> desuscribirUsuario() async {
    final topic = await AuthService.getTopicActual();
    if (topic == null || topic.isEmpty) return;
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      debugPrint('[FCM] 🚪 Desuscrito del topic: $topic');
    } catch (e) {
      debugPrint('[FCM] ❌ Error al desuscribir de $topic: $e');
    }
  }

  /// Suscripción al canal global. Se hace una sola vez al arrancar.
  static Future<void> suscribirGlobal() async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topicGlobal);
      debugPrint('[FCM] 🌐 Suscrito al topic global: $topicGlobal');
    } catch (e) {
      debugPrint('[FCM] ❌ Error al suscribir al topic global: $e');
    }
  }

  /// Re-suscribe al arrancar si ya había sesión activa.
  /// Necesario porque las suscripciones pueden perderse al
  /// reinstalar la app o al rotarse el token de FCM.
  static Future<void> restaurarSuscripcion() async {
    final topic = await AuthService.getTopicActual();
    if (topic == null || topic.isEmpty) {
      debugPrint('[FCM] Sin sesión previa, no hay topic que restaurar.');
      return;
    }
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      debugPrint('[FCM] ♻️ Suscripción restaurada: $topic');
    } catch (e) {
      debugPrint('[FCM] ❌ Error al restaurar $topic: $e');
    }
  }
}
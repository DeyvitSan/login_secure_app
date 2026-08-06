import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  static const _storage = FlutterSecureStorage();

  // Keys
  static const _keyToken = 'session_token';
  static const _keyInactivityMinutes = 'inactivity_minutes';
  static const _keyUserId = 'user_id';           // ⬅️ NUEVO
  static const _keyTopicActual = 'fcm_topic';    // ⬅️ NUEVO

  // Defaults
  static const int defaultInactivityMinutes = 5;

  //Guardar sesión
  static Future<void> saveSession({
    required String token,
    required String userId,
    int inactivityMinutes = defaultInactivityMinutes,
  }) async {
    await Future.wait([
      _storage.write(key: _keyToken, value: token),
      _storage.write(
          key: _keyInactivityMinutes, value: inactivityMinutes.toString()),
    ]);
  }

  //Leer token
  static Future<String?> getToken() async {
    return await _storage.read(key: _keyToken);
  }

  static Future<String?> getUserId() async {
    return await _storage.read(key: _keyUserId);
  }

  // ⬇️ NUEVO: guardamos el topic para poder desuscribirnos después
  static Future<void> saveTopicActual(String topic) =>
      _storage.write(key: _keyTopicActual, value: topic);

  // ⬇️ NUEVO
  static Future<String?> getTopicActual() =>
      _storage.read(key: _keyTopicActual);

  //Leer tiempo de inactividad
  static Future<int> getInactivityMinutes() async {
    final value = await _storage.read(key: _keyInactivityMinutes);
    return int.tryParse(value ?? '') ?? defaultInactivityMinutes;
  }

  //Verificar si hay sesión activa
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  //Cerrar sesión (limpia todo)
  static Future<void> logout() async {
    await _storage.deleteAll();
  }
}
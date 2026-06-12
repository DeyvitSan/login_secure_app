import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

class FakeGpsDetector {
  static const _channel = MethodChannel('com.example.app/fake_gps');

  ///[true] si se detecta un Fake GPS activo.
  static Future<bool> isFakeGpsDetected() async {
    //¿La posición actual viene de un proveedor simulado?
    final bool positionMocked = await _checkPositionIsMocked();
    if (positionMocked) return true;

    //Hay apps instaladas con permiso de mock location?
    final bool hasMockApp = await _checkMockLocationApps();
    if (hasMockApp) return true;

    return false;
  }

  //geolocator: position.isMocked
  static Future<bool> _checkPositionIsMocked() async {
    try {
      //Verifica que el servicio de ubicación esté habilitado
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;

      //Verifica solicita permisos
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return false;
      }

      //obtiene la posición y revisa el flag isMocked
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      return position.isMocked; // ← true si es Fake GPS
    } catch (_) {
      return false;
    }
  }

  // Capa 2 – Canal nativo: apps con mock permission
  static Future<bool> _checkMockLocationApps() async {
    try {
      final result = await _channel.invokeMethod<bool>('checkMockLocationApps');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }
}
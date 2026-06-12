import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();

  static const keyApiKeyEdge = 'api_key_edge_device';
  static const keyTokenAuth = 'token_auth_productor';
  static const keyGpsCoords = 'coordenadas_gps_parcela';
  static const keyDbCreds = 'credenciales_db_local';

  static const List<String> allKeys = [
    keyApiKeyEdge,
    keyTokenAuth,
    keyGpsCoords,
    keyDbCreds,
  ];

  static Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  static Future<String?> read(String key) => _storage.read(key: key);

  static Future<Map<String, String?>> readAll() async {
    final Map<String, String?> result = {};
    for (final k in allKeys) {
      result[k] = await _storage.read(key: k);
    }
    return result;
  }

  static Future<void> fillMockData() async {
    await write(keyApiKeyEdge, 'edge_api_key_7f3a9c2b1e8d4f6a');
    await write(keyTokenAuth, 'jwt_prod_eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9');
    await write(keyGpsCoords, '16.7569,-93.1292');
    await write(keyDbCreds, 'user=moniguard_local;pass=Cacao2025!');
  }

  static Future<void> wipeAll() => _storage.deleteAll();
}
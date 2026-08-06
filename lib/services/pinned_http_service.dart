import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

/// Excepción específica para fallos de pinning.
/// Nos permite distinguir un MitM de un simple "no hay internet".
class PinningException implements Exception {
  final String message;
  final String? fingerprintRecibido;

  PinningException(this.message, {this.fingerprintRecibido});

  @override
  String toString() => message;
}

class PinnedHttpService {
  /// Host que vamos a consumir.
  static const String host = 'api.github.com';
  static const String baseUrl = 'https://api.github.com';

  /// ─────────────────────────────────────────────────────────────
  /// PINES SHA-256 (huellas del certificado del servidor en DER).
  ///
  /// Se acepta la conexión si el certificado presentado coincide
  /// con CUALQUIERA de estos valores (pin primario + pin de respaldo).
  ///
  /// ⚠️ REEMPLAZA ESTOS VALORES con la salida real de:
  ///    openssl s_client -connect api.github.com:443 \
  ///      -servername api.github.com < /dev/null 2>/dev/null \
  ///      | openssl x509 -noout -fingerprint -sha256
  /// ─────────────────────────────────────────────────────────────
  static const List<String> pinesPermitidos = [
    'B4:2B:6A:E8:52:14:F3:1F:3E:F5:D4:8E:11:80:A4:6F:B9:C0:D7:D8:FE:8F:D2:02:25:66:50:CD:52:E0:59:E8', // pin primario
    // '11:22:33:...', // pin de respaldo (certificado de rotación)
  ];

  /// Último fingerprint observado — útil para el log del reporte.
  static String? ultimoFingerprintVisto;

  // ── Normaliza "AA:BB:CC" → "aabbcc" para comparar sin ambigüedad ──
  static String _normalizar(String fp) =>
      fp.replaceAll(':', '').replaceAll(' ', '').toLowerCase();

  static final Set<String> _pinesNormalizados =
  pinesPermitidos.map(_normalizar).toSet();

  /// Calcula el SHA-256 del certificado en formato DER.
  /// Equivale exactamente a `openssl x509 -fingerprint -sha256`.
  static String calcularFingerprint(X509Certificate cert) {
    return sha256.convert(cert.der).toString();
  }

  /// ─────────────────────────────────────────────────────────────
  /// CLIENTE CON PINNING
  /// ─────────────────────────────────────────────────────────────
  static Dio crearClienteConPinning() {
    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: {'Accept': 'application/vnd.github+json'},
    ));

    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient(
          context: SecurityContext(withTrustedRoots: true),
        );
        // Si el certificado no lo firma una CA del sistema, se rechaza.
        client.badCertificateCallback = (cert, h, p) {
          ultimoFingerprintVisto = calcularFingerprint(cert);
          debugPrint('[PINNING] Cadena NO confiable para $h:$p');
          debugPrint('[PINNING] Fingerprint intruso: $ultimoFingerprintVisto');
          return false;
        };
        return client;
      },

      // Segunda barrera: aunque la cadena sea válida, el certificado
      // debe coincidir con nuestro pin.
      validateCertificate: (cert, h, p) {
        if (cert == null) {
          debugPrint('[PINNING] No se recibió certificado.');
          return false;
        }
        final fp = calcularFingerprint(cert);
        ultimoFingerprintVisto = fp;

        final ok = _pinesNormalizados.contains(_normalizar(fp));
        debugPrint('[PINNING] Host: $h');
        debugPrint('[PINNING] Emisor: ${cert.issuer}');
        debugPrint('[PINNING] Subject: ${cert.subject}');
        debugPrint('[PINNING] Válido hasta: ${cert.endValidity}');
        debugPrint('[PINNING] SHA-256 recibido: $fp');
        debugPrint(ok
            ? '[PINNING] ✅ COINCIDE con el pin. Conexión permitida.'
            : '[PINNING] ⛔ NO COINCIDE. Posible MitM. Abortando.');
        return ok;
      },
    );

    return dio;
  }

  /// ─────────────────────────────────────────────────────────────
  /// CLIENTE SIN PINNING (solo para la demostración del ataque)
  /// ─────────────────────────────────────────────────────────────
  static Dio crearClienteSinPinning() {
    return Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: {'Accept': 'application/vnd.github+json'},
    ));
  }

  /// Petición real a la API. `conPinning` decide qué cliente usar.
  static Future<Map<String, dynamic>> obtenerRepo({
    required bool conPinning,
    String ruta = '/repos/flutter/flutter',
  }) async {
    final dio = conPinning ? crearClienteConPinning() : crearClienteSinPinning();

    try {
      final res = await dio.get(ruta);
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      // Traducimos el error de bajo nivel a algo entendible en la UI.
      final causa = e.error;

      final esFalloTls = e.type == DioExceptionType.badCertificate ||
          causa is HandshakeException ||
          causa is TlsException ||
          (causa is SocketException &&
              causa.osError?.message.contains('CERTIFICATE') == true);

      if (esFalloTls) {
        throw PinningException(
          'Certificado del servidor NO confiable. '
              'La conexión fue abortada para proteger tus datos.',
          fingerprintRecibido: ultimoFingerprintVisto,
        );
      }
      rethrow;
    }
  }
}
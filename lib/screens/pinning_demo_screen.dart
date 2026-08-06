import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../services/pinned_http_service.dart';

class PinningDemoScreen extends StatefulWidget {
  const PinningDemoScreen({super.key});

  @override
  State<PinningDemoScreen> createState() => _PinningDemoScreenState();
}

class _PinningDemoScreenState extends State<PinningDemoScreen> {
  bool _cargando = false;
  bool _bloqueado = false;
  String _titulo = 'Sin peticiones aún';
  String _detalle = 'Presiona un botón para lanzar una petición HTTPS.';
  String? _fingerprint;

  Future<void> _lanzar({required bool conPinning}) async {
    setState(() {
      _cargando = true;
      _bloqueado = false;
      _titulo = 'Conectando...';
      _detalle = '';
      _fingerprint = null;
    });

    try {
      final data = await PinnedHttpService.obtenerRepo(conPinning: conPinning);
      setState(() {
        _bloqueado = false;
        _titulo = conPinning
            ? '✅ Conexión exitosa (CON pinning)'
            : '⚠️ Conexión exitosa (SIN pinning)';
        _detalle = 'Repositorio: ${data['full_name']}\n'
            'Stars: ${data['stargazers_count']}\n'
            'Lenguaje: ${data['language']}\n\n'
            'SHA-256 validado:\n'
            '${PinnedHttpService.ultimoFingerprintVisto ?? "n/a (sin validación)"}';
      });
    } on PinningException catch (e) {
      setState(() {
        _bloqueado = true;
        _titulo = '⛔ CONEXIÓN BLOQUEADA';
        _detalle = e.message;
        _fingerprint = e.fingerprintRecibido;
      });
    } on DioException catch (e) {
      setState(() {
        _bloqueado = true;
        _titulo = '❌ Error de red';
        _detalle = '${e.type}\n${e.message ?? ""}';
      });
    } catch (e) {
      setState(() {
        _bloqueado = true;
        _titulo = '❌ Error inesperado';
        _detalle = e.toString();
      });
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorEstado = _bloqueado
        ? Colors.red.shade700
        : (_titulo.startsWith('✅') ? Colors.green.shade700 : Colors.blueGrey);

    return Scaffold(
      appBar: AppBar(title: const Text('C3 - HTTPS Pinning')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.blueGrey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Servidor objetivo',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(PinnedHttpService.baseUrl),
                    const SizedBox(height: 8),
                    const Text('Pin configurado (SHA-256)',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      PinnedHttpService.pinesPermitidos.first,
                      style: const TextStyle(
                          fontFamily: 'monospace', fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.verified_user),
              label: const Text('Petición CON pinning'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _cargando ? null : () => _lanzar(conPinning: true),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.lock_open),
              label: const Text('Petición SIN pinning (vulnerable)'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _cargando ? null : () => _lanzar(conPinning: false),
            ),
            const SizedBox(height: 24),
            if (_cargando)
              const Center(child: CircularProgressIndicator())
            else
              Card(
                color: _bloqueado ? Colors.red.shade50 : null,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: colorEstado, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _titulo,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: colorEstado,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        _detalle,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 12),
                      ),
                      if (_fingerprint != null) ...[
                        const SizedBox(height: 12),
                        const Text('Fingerprint recibido (intruso):',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        SelectableText(
                          _fingerprint!,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
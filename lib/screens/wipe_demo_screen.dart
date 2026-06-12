import 'package:flutter/material.dart';
import '../services/secure_storage_service.dart';

class WipeDemoScreen extends StatefulWidget {
  const WipeDemoScreen({super.key});

  @override
  State<WipeDemoScreen> createState() => WipeDemoScreenState();
}

class WipeDemoScreenState extends State<WipeDemoScreen> {
  Map<String, String?> _data = {};
  bool _loading = true;

  // Instancia estática para que FCM pueda refrescar la UI si está abierta
  static WipeDemoScreenState? instance;

  @override
  void initState() {
    super.initState();
    instance = this;
    _loadData();
  }

  @override
  void dispose() {
    instance = null;
    super.dispose();
  }

  Future<void> _loadData() async {
    final result = await SecureStorageService.readAll();
    setState(() {
      _data = result;
      _loading = false;
    });
  }

  Future<void> _fillMockData() async {
    await SecureStorageService.fillMockData();
    await _loadData();
  }

  Future<void> _wipeNow() async {
    await SecureStorageService.wipeAll();
    await _loadData();
  }

  // Llamado externamente desde el handler de FCM en foreground
  void refreshFromWipe() {
    if (mounted) _loadData();
  }

  String _labelFor(String key) {
    switch (key) {
      case SecureStorageService.keyApiKeyEdge:
        return 'API Key Edge Device';
      case SecureStorageService.keyTokenAuth:
        return 'Token Auth Productor';
      case SecureStorageService.keyGpsCoords:
        return 'Coordenadas GPS Parcela';
      case SecureStorageService.keyDbCreds:
        return 'Credenciales DB Local';
      default:
        return key;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Demo - Wipe Remoto')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...SecureStorageService.allKeys.map((key) {
            final value = _data[key];
            final hasData = value != null && value.isNotEmpty;
            return Card(
              child: ListTile(
                leading: Icon(
                  hasData ? Icons.lock : Icons.lock_open,
                  color: hasData ? Colors.green : Colors.red,
                ),
                title: Text(_labelFor(key)),
                subtitle: Text(
                  hasData ? value! : 'VACÍO',
                  style: TextStyle(
                    color: hasData ? Colors.black87 : Colors.red,
                    fontWeight: hasData ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Rellenar Datos'),
            onPressed: _fillMockData,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            icon: const Icon(Icons.delete_forever),
            label: const Text('Wipe Manual (test)'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: _wipeNow,
          ),
        ],
      ),
    );
  }
}
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'audio_service.dart';

void main() {
  runApp(const WiemApp());
}

class WiemApp extends StatelessWidget {
  const WiemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WIEM',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const PantallaMonitor(),
    );
  }
}

// ============================================================
// PANTALLA PRINCIPAL
// ============================================================
class PantallaMonitor extends StatefulWidget {
  const PantallaMonitor({super.key});

  @override
  State<PantallaMonitor> createState() => _PantallaMonitorState();
}

class _PantallaMonitorState extends State<PantallaMonitor> {
  final _ipController = TextEditingController(text: '192.168.1.100');
  final _audioService = AudioService();

  List<Map<String, dynamic>> _canales = [];
  int? _canalSeleccionado;
  bool _conectado = false;
  bool _cargando = false;
  String? _error;

  // --------------------------------------------------------
  // FETCHEAR lista de canales del servidor
  // --------------------------------------------------------
  Future<void> _cargarCanales() async {
    setState(() { _cargando = true; _error = null; });
    try {
      final res = await http
          .get(Uri.parse('http://${_ipController.text}:3000/canales'))
          .timeout(const Duration(seconds: 3));

      final lista = jsonDecode(res.body) as List;
      setState(() {
        _canales = lista.cast<Map<String, dynamic>>();
        _cargando = false;
        if (_canales.isNotEmpty) {
          _canalSeleccionado = _canales[0]['id'];
        }
      });
    } catch (e) {
      setState(() {
        _error = 'No se pudo conectar al servidor';
        _cargando = false;
      });
    }
  }

  // --------------------------------------------------------
  // CONECTAR / DESCONECTAR audio
  // --------------------------------------------------------
  Future<void> _toggleConexion() async {
    if (_conectado) {
      await _audioService.desconectar();
      setState(() => _conectado = false);
      return;
    }

    if (_canalSeleccionado == null) return;

    await _audioService.conectar(
      serverIp: _ipController.text,
      canalId: _canalSeleccionado!,
      onError: (msg) => setState(() => _error = msg),
    );

    setState(() => _conectado = true);
  }

  @override
  void dispose() {
    _audioService.desconectar();
    _ipController.dispose();
    super.dispose();
  }

  // --------------------------------------------------------
  // UI
  // --------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('WIEM', style: TextStyle(color: Colors.white)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            // Campo IP
            TextField(
              controller: _ipController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'IP del servidor',
                labelStyle: TextStyle(color: Colors.grey),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.deepPurple),
                ),
              ),
              keyboardType: TextInputType.number,
              enabled: !_conectado,
            ),

            const SizedBox(height: 16),

            // Botón buscar canales
            OutlinedButton(
              onPressed: _conectado ? null : _cargarCanales,
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              child: _cargando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Buscar canales'),
            ),

            const SizedBox(height: 24),

            // Lista de canales
            if (_canales.isNotEmpty) ...[
              const Text(
                'Canal',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 8),
              ..._canales.map((canal) {
                final id = canal['id'] as int;
                final nombre = canal['nombre'] as String;
                final usuarios = canal['usuarios'] as int;
                final seleccionado = _canalSeleccionado == id;

                return GestureDetector(
                  onTap: _conectado ? null : () => setState(() => _canalSeleccionado = id),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: seleccionado ? Colors.deepPurple : Colors.grey.shade800,
                        width: seleccionado ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(nombre, style: const TextStyle(color: Colors.white)),
                        Text(
                          '$usuarios 🎧',
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 24),
            ],

            // Error
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),

            // Botón conectar
            if (_canalSeleccionado != null)
              ElevatedButton(
                onPressed: _toggleConexion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _conectado ? Colors.red : Colors.deepPurple,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  _conectado ? 'Desconectar' : 'Conectar',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),

            // Indicador conectado
            if (_conectado) ...[
              const SizedBox(height: 24),
              const Center(
                child: Column(
                  children: [
                    Icon(Icons.headphones, color: Colors.deepPurple, size: 48),
                    SizedBox(height: 8),
                    Text(
                      'Escuchando...',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
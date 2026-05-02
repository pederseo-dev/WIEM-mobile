import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_sound/flutter_sound.dart';

class AudioService {
  FlutterSoundPlayer? _player;
  RawDatagramSocket? _socket;
  bool _corriendo = false;

  Future<void> conectar({
    required String serverIp,
    required int canalId,
    required Function(String) onError,
  }) async {
    try {
      _player = FlutterSoundPlayer();
      await _player!.openPlayer();

      await _player!.startPlayerFromStream(
        codec: Codec.pcmFloat32,
        numChannels: 1,
        sampleRate: 48000,
        interleaved: true,   // ← mandamos bytes crudos como Uint8List
        bufferSize: 8192,    // ← debe ser potencia de 2
      );

      _socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      );

      _corriendo = true;

      // Le decimos al servidor a qué canal suscribirse
      final suscripcion = Uint8List(2);
      ByteData.view(suscripcion.buffer).setUint16(0, canalId, Endian.little);
      _socket!.send(suscripcion, InternetAddress(serverIp), 3001);

      _socket!.listen((RawSocketEvent event) {
        if (!_corriendo) return;
        if (event != RawSocketEvent.read) return;

        final datagram = _socket!.receive();
        if (datagram == null) return;
        if (datagram.data.length <= 2) return;

        // Saltamos los 2 bytes de header y mandamos el audio
        final audioBytes = Uint8List.fromList(datagram.data.sublist(2));
        _player!.uint8ListSink!.add(audioBytes);
      });

    } catch (e) {
      onError('Error al conectar: $e');
    }
  }

  Future<void> desconectar() async {
    _corriendo = false;
    _socket?.close();
    _socket = null;
    await _player?.stopPlayer();
    await _player?.closePlayer();
    _player = null;
  }

  bool get conectado => _corriendo;
}
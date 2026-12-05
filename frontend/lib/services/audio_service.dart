import 'dart:math' as math;
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  Timer? _previewTimer;

  bool get isPlaying => _isPlaying;

  // Generate synthetic WAV audio bytes for selected ringtones
  Uint8List _generateWavBytes(String soundName) {
    const int sampleRate = 22050;
    const double duration = 2.5; // seconds per loop cycle
    final int numSamples = (sampleRate * duration).toInt();
    final ByteData byteData = ByteData(44 + numSamples * 2);

    // RIFF header
    byteData.setUint8(0, 0x52); // 'R'
    byteData.setUint8(1, 0x49); // 'I'
    byteData.setUint8(2, 0x46); // 'F'
    byteData.setUint8(3, 0x46); // 'F'
    byteData.setUint32(4, 36 + numSamples * 2, Endian.little);
    byteData.setUint8(8, 0x57); // 'W'
    byteData.setUint8(9, 0x41); // 'A'
    byteData.setUint8(10, 0x56); // 'V'
    byteData.setUint8(11, 0x45); // 'E'

    // fmt subchunk
    byteData.setUint8(12, 0x66); // 'f'
    byteData.setUint8(13, 0x6D); // 'm'
    byteData.setUint8(14, 0x74); // 't'
    byteData.setUint8(15, 0x20); // ' '
    byteData.setUint32(16, 16, Endian.little); // Subchunk1Size
    byteData.setUint16(20, 1, Endian.little); // PCM
    byteData.setUint16(22, 1, Endian.little); // Mono channel
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * 2, Endian.little); // ByteRate
    byteData.setUint16(32, 2, Endian.little); // BlockAlign
    byteData.setUint16(34, 16, Endian.little); // BitsPerSample

    // data subchunk
    byteData.setUint8(36, 0x64); // 'd'
    byteData.setUint8(37, 0x61); // 'a'
    byteData.setUint8(38, 0x74); // 't'
    byteData.setUint8(39, 0x61); // 'a'
    byteData.setUint32(40, numSamples * 2, Endian.little);

    // Synthesize notes based on selected sound name
    for (int i = 0; i < numSamples; i++) {
      double t = i / sampleRate;
      double sample = 0;

      if (soundName.contains('Radar')) {
        // Fast dual pulsing radar beeps
        double cycle = t % 0.8;
        if (cycle < 0.15) {
          sample = math.sin(2 * math.pi * 880 * t) * (1 - cycle / 0.15);
        } else if (cycle >= 0.2 && cycle < 0.35) {
          sample =
              math.sin(2 * math.pi * 1174 * t) * (1 - (cycle - 0.2) / 0.15);
        }
      } else if (soundName.contains('Chimes')) {
        // Gentle soft pentatonic chimes
        final freqs = [523.25, 659.25, 783.99, 1046.50];
        int noteIdx = ((t / 0.6) % freqs.length).toInt();
        double noteT = t % 0.6;
        sample =
            math.sin(2 * math.pi * freqs[noteIdx] * noteT) *
            math.exp(-3.0 * noteT);
      } else {
        // "Cheerful Morning" - Upbeat chime arpeggio
        final freqs = [
          523.25,
          659.25,
          783.99,
          987.77,
          1046.50,
        ]; // C5, E5, G5, B5, C6
        int noteIdx = ((t / 0.35) % freqs.length).toInt();
        double noteT = t % 0.35;
        double envelope = math.exp(-3.5 * noteT);
        sample =
            (math.sin(2 * math.pi * freqs[noteIdx] * noteT) +
                0.3 * math.sin(2 * math.pi * (freqs[noteIdx] * 2) * noteT)) *
            envelope;
      }

      // 16-bit clamp
      int sampleInt = (sample * 24000).clamp(-32768, 32767).toInt();
      byteData.setInt16(44 + i * 2, sampleInt, Endian.little);
    }

    return byteData.buffer.asUint8List();
  }

  Future<void> startAlarmRingtone({
    String sound = 'Cheerful Morning',
    String? soundUri,
    double volume = 0.9,
  }) async {
    try {
      _previewTimer?.cancel();
      _isPlaying = true;
      await _player.setVolume(volume);
      await _player.setReleaseMode(ReleaseMode.loop);
      if (soundUri != null && soundUri.isNotEmpty) {
        await _player.play(DeviceFileSource(soundUri));
      } else {
        await _player.play(BytesSource(_generateWavBytes(sound)));
      }
    } catch (e) {
      if (kDebugMode) {
        print('AudioService error: $e');
      }
    }
  }

  Future<void> stopAlarmRingtone() async {
    try {
      _previewTimer?.cancel();
      _previewTimer = null;
      _isPlaying = false;
      await _player.stop();
    } catch (e) {
      if (kDebugMode) {
        print('AudioService stop error: $e');
      }
    }
  }

  Future<void> previewAlarmSound({
    required String sound,
    String? soundUri,
  }) async {
    try {
      _previewTimer?.cancel();
      await _player.stop();
      await _player.setVolume(0.9);
      await _player.setReleaseMode(ReleaseMode.stop);
      if (soundUri != null && soundUri.isNotEmpty) {
        await _player.play(DeviceFileSource(soundUri));
      } else {
        await _player.play(BytesSource(_generateWavBytes(sound)));
      }
      _previewTimer = Timer(const Duration(seconds: 5), () {
        _player.stop();
        _previewTimer = null;
      });
    } catch (e) {
      if (kDebugMode) print('AudioService preview error: $e');
    }
  }

  Future<void> playSuccessChime() async {
    try {
      // Play a short celebratory flourish
      final wavBytes = _generateWavBytes('Cheerful Morning');
      final tempPlayer = AudioPlayer();
      await tempPlayer.setVolume(0.8);
      await tempPlayer.play(BytesSource(wavBytes));
      Future.delayed(const Duration(milliseconds: 1800), () {
        tempPlayer.dispose();
      });
    } catch (_) {}
  }
}

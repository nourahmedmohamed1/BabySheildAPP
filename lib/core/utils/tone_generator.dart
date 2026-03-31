// lib/core/utils/tone_generator.dart
//
// Generates in-memory WAV audio for alarm tones — no assets needed.
// Uses 16-bit signed PCM mono at 44100 Hz.

import 'dart:math';
import 'dart:typed_data';

class ToneGenerator {
  static const int _sampleRate = 44100;
  static const int _bitsPerSample = 16;
  static const int _channels = 1;

  /// Builds a WAV file as bytes.
  /// [frequencies] is a list of (freq Hz, durationMs) segments to chain.
  /// [gapMs] adds a silent pause between segments.
  static Uint8List buildWav({
    required List<({double freq, int ms})> segments,
    int gapMs = 80,
  }) {
    // Build PCM samples for each segment + gaps
    final allSamples = <int>[];
    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final nSamples = (_sampleRate * seg.ms ~/ 1000);
      for (int n = 0; n < nSamples; n++) {
        final t = n / _sampleRate;
        // Apply a small fade-in/out (10 ms) to avoid clicks
        final fadeLen = _sampleRate * 10 ~/ 1000;
        double env = 1.0;
        if (n < fadeLen) env = n / fadeLen;
        if (n > nSamples - fadeLen) env = (nSamples - n) / fadeLen;
        final sample = (sin(2 * pi * seg.freq * t) * 28000 * env).round();
        allSamples.add(sample.clamp(-32768, 32767));
      }
      // Gap (silence)
      if (i < segments.length - 1) {
        final gapSamples = _sampleRate * gapMs ~/ 1000;
        for (int g = 0; g < gapSamples; g++) {
          allSamples.add(0);
        }
      }
    }

    return _buildWavFile(allSamples);
  }

  /// Standard WAV header + PCM data
  static Uint8List _buildWavFile(List<int> samples) {
    final dataSize = samples.length * (_bitsPerSample ~/ 8);
    final fileSize = 44 + dataSize;
    final buf = ByteData(fileSize);

    // RIFF chunk
    buf.setUint8(0, 0x52); // 'R'
    buf.setUint8(1, 0x49); // 'I'
    buf.setUint8(2, 0x46); // 'F'
    buf.setUint8(3, 0x46); // 'F'
    buf.setUint32(4, fileSize - 8, Endian.little);
    buf.setUint8(8, 0x57);  // 'W'
    buf.setUint8(9, 0x41);  // 'A'
    buf.setUint8(10, 0x56); // 'V'
    buf.setUint8(11, 0x45); // 'E'

    // fmt sub-chunk
    buf.setUint8(12, 0x66); // 'f'
    buf.setUint8(13, 0x6D); // 'm'
    buf.setUint8(14, 0x74); // 't'
    buf.setUint8(15, 0x20); // ' '
    buf.setUint32(16, 16, Endian.little);        // sub-chunk size
    buf.setUint16(20, 1, Endian.little);         // PCM = 1
    buf.setUint16(22, _channels, Endian.little);
    buf.setUint32(24, _sampleRate, Endian.little);
    buf.setUint32(28, _sampleRate * _channels * (_bitsPerSample ~/ 8), Endian.little);
    buf.setUint16(32, _channels * (_bitsPerSample ~/ 8), Endian.little);
    buf.setUint16(34, _bitsPerSample, Endian.little);

    // data sub-chunk
    buf.setUint8(36, 0x64); // 'd'
    buf.setUint8(37, 0x61); // 'a'
    buf.setUint8(38, 0x74); // 't'
    buf.setUint8(39, 0x61); // 'a'
    buf.setUint32(40, dataSize, Endian.little);

    // PCM samples (16-bit signed little-endian)
    for (int i = 0; i < samples.length; i++) {
      buf.setInt16(44 + i * 2, samples[i], Endian.little);
    }

    return buf.buffer.asUint8List();
  }

  // ─── Predefined alarm presets ─────────────────────────────────────────────

  /// Critical alarm: fast high-pitched triple beep (repeating via just_audio loop)
  static Uint8List criticalAlarm() => buildWav(
        segments: [
          (freq: 1200, ms: 120),
          (freq: 1400, ms: 120),
          (freq: 1200, ms: 120),
          (freq: 1400, ms: 120),
          (freq: 1600, ms: 200),
        ],
        gapMs: 60,
      );

  /// Warning alarm: double medium-pitched beep
  static Uint8List warningAlarm() => buildWav(
        segments: [
          (freq: 880, ms: 200),
          (freq: 660, ms: 300),
        ],
        gapMs: 100,
      );
}

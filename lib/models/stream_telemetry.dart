enum AudioQualityTier {
  hiRes,
  lossless,
  lossy,
}

class StreamTelemetry {
  const StreamTelemetry({
    required this.codec,
    required this.sampleRateHz,
    required this.bitDepth,
    required this.bitrateKbps,
    required this.channels,
    required this.channelLayout,
  });

  final String codec;
  final int sampleRateHz;
  final int bitDepth;
  final int bitrateKbps;
  final int channels;
  final String channelLayout;

  static const Set<String> _losslessCodecs = {
    'flac',
    'alac',
    'pcm_s16le',
    'pcm_s24le',
    'pcm_s32le',
    'pcm_s16be',
    'pcm_s24be',
    'pcm_f32le',
    'pcm_f64le',
    'wavpack',
    'ape',
    'tta',
    'dsd_lsbf',
    'dsd_msbf',
    'dsd_lsbf_planar',
    'dsd_msbf_planar',
    'wmalossless',
  };

  bool get isLossless {
    final normalized = codec.toLowerCase();
    return _losslessCodecs.contains(normalized) ||
        normalized.startsWith('pcm_') ||
        normalized.startsWith('dsd_');
  }

  AudioQualityTier get qualityTier {
    if (!isLossless) return AudioQualityTier.lossy;
    if (bitDepth >= 24 || sampleRateHz > 48000) {
      return AudioQualityTier.hiRes;
    }
    return AudioQualityTier.lossless;
  }

  String get displayCodec {
    final lower = codec.toLowerCase();
    if (lower.startsWith('pcm_')) return 'WAV/PCM';
    if (lower.startsWith('dsd_')) return 'DSD';
    if (lower == 'wavpack') return 'WV';
    if (lower == 'vorbis') return 'OGG';
    return codec.toUpperCase();
  }

  String get formattedSampleRate {
    if (sampleRateHz <= 0) return '—';
    final khz = sampleRateHz / 1000.0;
    if (khz == khz.roundToDouble()) {
      return '${khz.round()} kHz';
    }
    return '${khz.toStringAsFixed(1)} kHz';
  }

  /// Example: "FLAC · 24-bit / 96 kHz"
  String get badgeSummary {
    final parts = <String>[displayCodec];
    if (bitDepth > 0 && sampleRateHz > 0) {
      parts.add('$bitDepth-bit / $formattedSampleRate');
    } else if (sampleRateHz > 0) {
      parts.add(formattedSampleRate);
    }
    return parts.join(' · ');
  }

  /// Extended studio telemetry: "FLAC · 24-bit / 96 kHz · 2840 kbps · 2ch"
  String get fullTelemetry {
    final parts = <String>[badgeSummary];
    if (bitrateKbps > 0) {
      parts.add('$bitrateKbps kbps');
    }
    if (channels > 0) {
      parts.add(channels == 2
          ? 'Stereo'
          : channels == 1
              ? 'Mono'
              : '${channels}ch');
    }
    return parts.join(' · ');
  }

  String get tierLabel {
    switch (qualityTier) {
      case AudioQualityTier.hiRes:
        return 'HI-RES';
      case AudioQualityTier.lossless:
        return 'LOSSLESS';
      case AudioQualityTier.lossy:
        return 'STD';
    }
  }

  static const empty = StreamTelemetry(
    codec: 'unknown',
    sampleRateHz: 44100,
    bitDepth: 16,
    bitrateKbps: 0,
    channels: 2,
    channelLayout: 'stereo',
  );
}

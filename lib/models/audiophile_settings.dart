import 'export_job.dart';

enum SampleRateOverride {
  followSource,
  hz44100,
  hz48000,
  hz96000,
  hz192000,
}

extension SampleRateOverrideX on SampleRateOverride {
  String get label => switch (this) {
        SampleRateOverride.followSource => 'Follow Source',
        SampleRateOverride.hz44100 => '44.1 kHz',
        SampleRateOverride.hz48000 => '48 kHz',
        SampleRateOverride.hz96000 => '96 kHz',
        SampleRateOverride.hz192000 => '192 kHz',
      };

  int? get hz => switch (this) {
        SampleRateOverride.followSource => null,
        SampleRateOverride.hz44100 => 44100,
        SampleRateOverride.hz48000 => 48000,
        SampleRateOverride.hz96000 => 96000,
        SampleRateOverride.hz192000 => 192000,
      };
}

enum OutputBitDepth {
  bit16,
  bit24,
  float32,
}

extension OutputBitDepthX on OutputBitDepth {
  String get label => switch (this) {
        OutputBitDepth.bit16 => '16-bit',
        OutputBitDepth.bit24 => '24-bit',
        OutputBitDepth.float32 => '32-bit Float',
      };

  String get mpvFormat => switch (this) {
        OutputBitDepth.bit16 => 's16',
        OutputBitDepth.bit24 => 's32',
        OutputBitDepth.float32 => 'float',
      };
}

enum DitherResamplerQuality {
  standard,
  highPrecisionTriangular,
  highPrecisionShibata,
}

extension DitherResamplerQualityX on DitherResamplerQuality {
  String get label => switch (this) {
        DitherResamplerQuality.standard => 'Standard',
        DitherResamplerQuality.highPrecisionTriangular =>
          'High-Precision (Triangular Dither)',
        DitherResamplerQuality.highPrecisionShibata =>
          'High-Precision (Shibata Noise Shaping)',
      };

  String get shortLabel => switch (this) {
        DitherResamplerQuality.standard => 'Standard',
        DitherResamplerQuality.highPrecisionTriangular => 'Triangular Dither',
        DitherResamplerQuality.highPrecisionShibata => 'Shibata Dither',
      };

  String? get ffmpegDitherMethod => switch (this) {
        DitherResamplerQuality.standard => null,
        DitherResamplerQuality.highPrecisionTriangular => 'triangular_hp',
        DitherResamplerQuality.highPrecisionShibata => 'shibata',
      };

  int get filterSize =>
      this == DitherResamplerQuality.standard ? 32 : 64;
}

enum ReplayGainMode {
  off,
  track,
  album,
}

extension ReplayGainModeX on ReplayGainMode {
  String get label => switch (this) {
        ReplayGainMode.off => 'Off',
        ReplayGainMode.track => 'Track',
        ReplayGainMode.album => 'Album',
      };

  String get mpvValue => switch (this) {
        ReplayGainMode.off => 'no',
        ReplayGainMode.track => 'track',
        ReplayGainMode.album => 'album',
      };
}

enum CrossfeedLevel {
  off,
  low,
  medium,
  high,
}

extension CrossfeedLevelX on CrossfeedLevel {
  String get label => switch (this) {
        CrossfeedLevel.off => 'Off',
        CrossfeedLevel.low => 'Low',
        CrossfeedLevel.medium => 'Medium',
        CrossfeedLevel.high => 'High',
      };

  /// Authentic FFmpeg `bs2b` parameters (Jan Meier / Chu Moy / Default profiles).
  String? get bs2bFilter => switch (this) {
        CrossfeedLevel.off => null,
        CrossfeedLevel.low => 'bs2b=fcut=650:feed=95',
        CrossfeedLevel.medium => 'bs2b=fcut=700:feed=60',
        CrossfeedLevel.high => 'bs2b=fcut=700:feed=45',
      };
}

enum PitchTuning {
  hz440,
  hz432,
}

extension PitchTuningX on PitchTuning {
  String get label => this == PitchTuning.hz440 ? '440 Hz' : '432 Hz';
  bool get is432 => this == PitchTuning.hz432;
}

class AudiophileSettings {
  const AudiophileSettings({
    this.sampleRateOverride = SampleRateOverride.followSource,
    this.bitDepth = OutputBitDepth.bit24,
    this.ditherQuality = DitherResamplerQuality.highPrecisionTriangular,
    this.replayGainMode = ReplayGainMode.off,
    this.autoAntiClipLimiter = true,
    this.crossfeedLevel = CrossfeedLevel.off,
    this.pitchTuning = PitchTuning.hz440,
    this.gaplessPlayback = true,
    this.crossfadeSeconds = 0.0,
    this.ignoreTracksUnder30s = false,
    this.defaultExportFormat = ExportFormat.flac24,
  });

  // 1. Audio Engine & Resampling (FFmpeg)
  final SampleRateOverride sampleRateOverride;
  final OutputBitDepth bitDepth;
  final DitherResamplerQuality ditherQuality;

  // 2. Headroom & Headphone DSP
  final ReplayGainMode replayGainMode;
  final bool autoAntiClipLimiter;
  final CrossfeedLevel crossfeedLevel;
  final PitchTuning pitchTuning;

  // 3. Playback & Library
  final bool gaplessPlayback;
  final double crossfadeSeconds;
  final bool ignoreTracksUnder30s;
  final ExportFormat defaultExportFormat;

  bool get hasActiveDspStages =>
      sampleRateOverride != SampleRateOverride.followSource ||
      crossfeedLevel != CrossfeedLevel.off ||
      pitchTuning != PitchTuning.hz440;

  AudiophileSettings copyWith({
    SampleRateOverride? sampleRateOverride,
    OutputBitDepth? bitDepth,
    DitherResamplerQuality? ditherQuality,
    ReplayGainMode? replayGainMode,
    bool? autoAntiClipLimiter,
    CrossfeedLevel? crossfeedLevel,
    PitchTuning? pitchTuning,
    bool? gaplessPlayback,
    double? crossfadeSeconds,
    bool? ignoreTracksUnder30s,
    ExportFormat? defaultExportFormat,
  }) {
    return AudiophileSettings(
      sampleRateOverride: sampleRateOverride ?? this.sampleRateOverride,
      bitDepth: bitDepth ?? this.bitDepth,
      ditherQuality: ditherQuality ?? this.ditherQuality,
      replayGainMode: replayGainMode ?? this.replayGainMode,
      autoAntiClipLimiter: autoAntiClipLimiter ?? this.autoAntiClipLimiter,
      crossfeedLevel: crossfeedLevel ?? this.crossfeedLevel,
      pitchTuning: pitchTuning ?? this.pitchTuning,
      gaplessPlayback: gaplessPlayback ?? this.gaplessPlayback,
      crossfadeSeconds:
          (crossfadeSeconds ?? this.crossfadeSeconds).clamp(0.0, 10.0),
      ignoreTracksUnder30s: ignoreTracksUnder30s ?? this.ignoreTracksUnder30s,
      defaultExportFormat: defaultExportFormat ?? this.defaultExportFormat,
    );
  }
}

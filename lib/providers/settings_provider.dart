import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audiophile_settings.dart';
import '../models/export_job.dart';
import 'app_providers.dart';
import 'equalizer_provider.dart';

class AudiophileSettingsNotifier extends StateNotifier<AudiophileSettings> {
  AudiophileSettingsNotifier(this._ref) : super(const AudiophileSettings()) {
    _load();
  }

  final Ref _ref;

  static const _kSampleRate = 'ap_sample_rate';
  static const _kBitDepth = 'ap_bit_depth';
  static const _kDither = 'ap_dither_quality';
  static const _kReplayGain = 'ap_replay_gain';
  static const _kAntiClip = 'ap_anti_clip_limiter';
  static const _kCrossfeed = 'ap_crossfeed_level';
  static const _kPitch = 'ap_pitch_tuning';
  static const _kGapless = 'ap_gapless_playback';
  static const _kCrossfade = 'ap_crossfade_seconds';
  static const _kIgnoreShort = 'ap_ignore_under_30s';
  static const _kDefaultExport = 'ap_default_export_format';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();

    T parseEnum<T extends Enum>(List<T> values, String? name, T fallback) {
      if (name == null) return fallback;
      for (final v in values) {
        if (v.name == name) return v;
      }
      return fallback;
    }

    state = AudiophileSettings(
      sampleRateOverride: parseEnum(
        SampleRateOverride.values,
        prefs.getString(_kSampleRate),
        SampleRateOverride.followSource,
      ),
      bitDepth: parseEnum(
        OutputBitDepth.values,
        prefs.getString(_kBitDepth),
        OutputBitDepth.bit24,
      ),
      ditherQuality: parseEnum(
        DitherResamplerQuality.values,
        prefs.getString(_kDither),
        DitherResamplerQuality.highPrecisionTriangular,
      ),
      replayGainMode: parseEnum(
        ReplayGainMode.values,
        prefs.getString(_kReplayGain),
        ReplayGainMode.off,
      ),
      autoAntiClipLimiter: prefs.getBool(_kAntiClip) ?? true,
      crossfeedLevel: parseEnum(
        CrossfeedLevel.values,
        prefs.getString(_kCrossfeed),
        CrossfeedLevel.off,
      ),
      pitchTuning: parseEnum(
        PitchTuning.values,
        prefs.getString(_kPitch),
        PitchTuning.hz440,
      ),
      gaplessPlayback: prefs.getBool(_kGapless) ?? true,
      crossfadeSeconds: (prefs.getDouble(_kCrossfade) ?? 0.0).clamp(0.0, 10.0),
      ignoreTracksUnder30s: prefs.getBool(_kIgnoreShort) ?? false,
      defaultExportFormat: parseEnum(
        ExportFormat.values,
        prefs.getString(_kDefaultExport),
        ExportFormat.flac24,
      ),
    );

    await _syncToAudioEngine();
  }

  Future<void> _saveAndSync(AudiophileSettings next) async {
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString(_kSampleRate, next.sampleRateOverride.name),
      prefs.setString(_kBitDepth, next.bitDepth.name),
      prefs.setString(_kDither, next.ditherQuality.name),
      prefs.setString(_kReplayGain, next.replayGainMode.name),
      prefs.setBool(_kAntiClip, next.autoAntiClipLimiter),
      prefs.setString(_kCrossfeed, next.crossfeedLevel.name),
      prefs.setString(_kPitch, next.pitchTuning.name),
      prefs.setBool(_kGapless, next.gaplessPlayback),
      prefs.setDouble(_kCrossfade, next.crossfadeSeconds),
      prefs.setBool(_kIgnoreShort, next.ignoreTracksUnder30s),
      prefs.setString(_kDefaultExport, next.defaultExportFormat.name),
    ]);
    await _syncToAudioEngine();
  }

  Future<void> _syncToAudioEngine() async {
    final handler = _ref.read(audioHandlerProvider);
    final eqState = _ref.read(equalizerProvider);
    await handler.applyAudiophileSettings(
      state,
      activeEq: eqState.workingEq,
      eqEnabled: eqState.eqEnabled,
    );
  }

  Future<void> setSampleRateOverride(SampleRateOverride v) =>
      _saveAndSync(state.copyWith(sampleRateOverride: v));

  Future<void> setBitDepth(OutputBitDepth v) =>
      _saveAndSync(state.copyWith(bitDepth: v));

  Future<void> setDitherQuality(DitherResamplerQuality v) =>
      _saveAndSync(state.copyWith(ditherQuality: v));

  Future<void> setReplayGainMode(ReplayGainMode v) =>
      _saveAndSync(state.copyWith(replayGainMode: v));

  Future<void> setAutoAntiClipLimiter(bool v) =>
      _saveAndSync(state.copyWith(autoAntiClipLimiter: v));

  Future<void> setCrossfeedLevel(CrossfeedLevel v) =>
      _saveAndSync(state.copyWith(crossfeedLevel: v));

  Future<void> setPitchTuning(PitchTuning v) =>
      _saveAndSync(state.copyWith(pitchTuning: v));

  Future<void> setGaplessPlayback(bool v) =>
      _saveAndSync(state.copyWith(gaplessPlayback: v));

  Future<void> setCrossfadeSeconds(double v) =>
      _saveAndSync(state.copyWith(crossfadeSeconds: v));

  Future<void> setIgnoreTracksUnder30s(bool v) =>
      _saveAndSync(state.copyWith(ignoreTracksUnder30s: v));

  Future<void> setDefaultExportFormat(ExportFormat v) =>
      _saveAndSync(state.copyWith(defaultExportFormat: v));
}

final audiophileSettingsProvider =
    StateNotifierProvider<AudiophileSettingsNotifier, AudiophileSettings>((ref) {
  return AudiophileSettingsNotifier(ref);
});

/// Measures and clears FFmpeg DSP & temp caches (PCM waveform temps, DSP renders, cover cache).
class DspCacheNotifier extends StateNotifier<AsyncValue<double>> {
  DspCacheNotifier() : super(const AsyncValue.loading()) {
    refreshCacheSize();
  }

  Future<List<FileSystemEntity>> _collectCacheEntries() async {
    final temp = await getTemporaryDirectory();
    if (!await temp.exists()) return const [];
    final entries = <FileSystemEntity>[];
    await for (final entity in temp.list(recursive: true, followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is File &&
          (name.startsWith('wf_') ||
              entity.path.contains('${p.separator}dsp_cache${p.separator}') ||
              entity.path.contains('${p.separator}covers${p.separator}') ||
              name.endsWith('.pcm') ||
              name.endsWith('.wav') ||
              name.endsWith('.flac'))) {
        entries.add(entity);
      }
    }
    return entries;
  }

  Future<void> refreshCacheSize() async {
    try {
      final entries = await _collectCacheEntries();
      int totalBytes = 0;
      for (final e in entries) {
        if (e is File && await e.exists()) {
          totalBytes += await e.length();
        }
      }
      state = AsyncValue.data(totalBytes / (1024.0 * 1024.0));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<double> clearCache() async {
    final entries = await _collectCacheEntries();
    int freedBytes = 0;
    for (final e in entries) {
      if (e is File && await e.exists()) {
        try {
          freedBytes += await e.length();
          await e.delete();
        } catch (_) {}
      }
    }
    await refreshCacheSize();
    return freedBytes / (1024.0 * 1024.0);
  }
}

final dspCacheSizeMbProvider =
    StateNotifierProvider<DspCacheNotifier, AsyncValue<double>>((ref) {
  return DspCacheNotifier();
});

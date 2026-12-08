import 'dart:math' as math;

import '../models/audiophile_settings.dart';
import '../models/custom_eq.dart';

/// Pure DSP filtergraph compiler shared by:
/// 1) Live `media_kit` (`libmpv`) real-time audio filtering
/// 2) Offline `FFmpegKit` lossless/MP3 mastering export
class EqFilterBuilder {
  /// Builds the full precision FFmpeg `-af` filtergraph combining:
  /// - Custom 10-band parametric EQ + auto-preamp
  /// - Headphone crossfeed (`bs2b`)
  /// - Reference pitch tuning (432 Hz via `asetrate` + high-precision resample)
  /// - Sample rate override & dithering (`aresample`)
  /// - Auto anti-clip limiter (`alimiter`)
  static String buildParametricFiltergraph(
    CustomEq? eq, {
    AudiophileSettings? settings,
    int sourceSampleRateHz = 44100,
    bool eqEnabled = true,
  }) {
    final stages = <String>[];
    final activeEq = (eqEnabled && eq != null && !eq.isFlat) ? eq : null;

    if (activeEq != null) {
      final preamp = activeEq.effectivePreampDb;
      if (preamp.abs() >= 0.05) {
        stages.add('volume=${preamp.toStringAsFixed(2)}dB');
      }

      for (final band in activeEq.bands) {
        if (band.gainDb.abs() < 0.05) continue;
        final f = band.frequencyHz == band.frequencyHz.roundToDouble()
            ? band.frequencyHz.round().toString()
            : band.frequencyHz.toStringAsFixed(2);
        final q = band.qFactor.toStringAsFixed(2);
        final g = band.gainDb.toStringAsFixed(2);
        stages.add('equalizer=f=$f:t=q:w=$q:g=$g');
      }
    }

    // Headphone Crossfeed (bs2b)
    final bs2b = settings?.crossfeedLevel.bs2bFilter;
    if (bs2b != null) {
      stages.add(bs2b);
    }

    // Reference Pitch Tuning (440 Hz -> 432 Hz) & Sample Rate / Dither Resampling
    final safeSourceSr = sourceSampleRateHz > 0 ? sourceSampleRateHz : 44100;
    final targetSr = settings?.sampleRateOverride.hz ?? safeSourceSr;
    final ditherMethod = settings?.ditherQuality.ffmpegDitherMethod;
    final filterSize = settings?.ditherQuality.filterSize ?? 64;

    if (settings != null && settings.pitchTuning.is432) {
      final pitchedRate = (safeSourceSr * 432.0 / 440.0).toStringAsFixed(2);
      final resampleArgs = <String>[
        '$targetSr',
        'resampler=swr',
        'filter_size=$filterSize',
        'cutoff=0.98',
        if (ditherMethod != null) 'dither_method=$ditherMethod',
      ];
      stages.add('asetrate=$pitchedRate,aresample=${resampleArgs.join(':')}');
    } else if (settings != null &&
        settings.sampleRateOverride != SampleRateOverride.followSource) {
      final resampleArgs = <String>[
        '$targetSr',
        'resampler=swr',
        'filter_size=$filterSize',
        'cutoff=0.98',
        if (ditherMethod != null) 'dither_method=$ditherMethod',
      ];
      stages.add('aresample=${resampleArgs.join(':')}');
    }

    // Auto Anti-Clip Limiter (`alimiter`)
    final wantsLimiter = (settings?.autoAntiClipLimiter ?? false) ||
        (activeEq?.limiterEnabled ?? false);
    if (wantsLimiter && stages.isNotEmpty) {
      stages.add(
        'alimiter=level_in=1:level_out=1:limit=0.988:attack=5:release=50:asc=1',
      );
    }

    return stages.join(',');
  }

  /// Slim-build fallback using `superequalizer` + `volume` for Android
  /// `media_kit_libs_android_audio` builds where `equalizer`/`bs2b` may be absent.
  static String buildSuperEqualizerFiltergraph(
    CustomEq? eq, {
    bool eqEnabled = true,
  }) {
    if (!eqEnabled || eq == null || eq.isFlat) return '';

    const superEqCenters = <double>[
      65,
      92,
      131,
      185,
      262,
      370,
      523,
      740,
      1047,
      1480,
      2093,
      2960,
      4186,
      5920,
      8372,
      11840,
      16744,
      20000,
    ];

    final parts = <String>[];
    final preamp = eq.effectivePreampDb;
    if (preamp.abs() >= 0.05) {
      parts.add('volume=${preamp.toStringAsFixed(2)}dB');
    }

    final bandArgs = <String>[];
    for (int i = 0; i < superEqCenters.length; i++) {
      final db = eq.responseAtFrequency(superEqCenters[i]).clamp(-12.0, 12.0);
      final linear = math.pow(10.0, db / 20.0).toDouble().clamp(0.1, 4.0);
      bandArgs.add('${i + 1}b=${linear.toStringAsFixed(3)}');
    }
    parts.add('superequalizer=${bandArgs.join(':')}');

    return parts.join(',');
  }
}

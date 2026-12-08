import 'package:flutter_test/flutter_test.dart';
import 'package:music_library/models/ab_loop_state.dart';
import 'package:music_library/models/audiophile_settings.dart';
import 'package:music_library/models/custom_eq.dart';
import 'package:music_library/models/eq_band.dart';
import 'package:music_library/services/eq_filter_builder.dart';

void main() {
  group('CustomEq & EqFilterBuilder', () {
    test('flat curve without DSP settings produces empty filtergraph', () {
      final flat = CustomEq.emptyDraft();
      expect(flat.isFlat, isTrue);
      expect(EqFilterBuilder.buildParametricFiltergraph(flat), isEmpty);
      expect(EqFilterBuilder.buildSuperEqualizerFiltergraph(flat), isEmpty);
    });

    test('auto-preamp attenuates by max positive boost + 1.0 dB margin', () {
      final bands = EqBand.flatBands();
      bands[0] = bands[0].copyWith(gainDb: 5.0);
      bands[1] = bands[1].copyWith(gainDb: 3.5);
      final eq = CustomEq.emptyDraft().copyWith(
        name: 'Warm Sub',
        bands: bands,
        autoPreampEnabled: true,
        limiterEnabled: true,
      );

      expect(eq.autoPreampDb, closeTo(-6.0, 0.001));
      expect(eq.effectivePreampDb, closeTo(-6.0, 0.001));

      final af = EqFilterBuilder.buildParametricFiltergraph(eq);
      expect(af, contains('volume=-6.00dB'));
      expect(af, contains('equalizer=f=31.25:t=q:w=1.41:g=5.00'));
      expect(af, contains('equalizer=f=62.50:t=q:w=1.41:g=3.50'));
      expect(af, contains('alimiter='));
    });

    test('builds bs2b crossfeed, 432Hz pitch resample, and shibata dither', () {
      const settings = AudiophileSettings(
        sampleRateOverride: SampleRateOverride.hz96000,
        ditherQuality: DitherResamplerQuality.highPrecisionShibata,
        crossfeedLevel: CrossfeedLevel.medium,
        pitchTuning: PitchTuning.hz432,
        autoAntiClipLimiter: true,
      );

      final af = EqFilterBuilder.buildParametricFiltergraph(
        null,
        settings: settings,
        sourceSampleRateHz: 48000,
        eqEnabled: false,
      );

      expect(af, contains('bs2b=fcut=700:feed=60'));
      expect(af, contains('asetrate=47127.27'));
      expect(af, contains('aresample=96000:resampler=swr:filter_size=64:cutoff=0.98:dither_method=shibata'));
      expect(af, contains('alimiter='));
    });

    test('disables alimiter when autoAntiClipLimiter and EQ limiter are off', () {
      const settings = AudiophileSettings(
        sampleRateOverride: SampleRateOverride.hz48000,
        ditherQuality: DitherResamplerQuality.standard,
        autoAntiClipLimiter: false,
      );

      final af = EqFilterBuilder.buildParametricFiltergraph(
        null,
        settings: settings,
        sourceSampleRateHz: 44100,
        eqEnabled: false,
      );

      expect(af, contains('aresample=48000:resampler=swr:filter_size=32'));
      expect(af, isNot(contains('alimiter=')));
    });

    test('superequalizer fallback produces valid 18-band linear chain', () {
      final bands = EqBand.flatBands();
      bands[2] = bands[2].copyWith(gainDb: 4.0);
      final eq = CustomEq.emptyDraft().copyWith(bands: bands);

      final superAf = EqFilterBuilder.buildSuperEqualizerFiltergraph(eq);
      expect(superAf, contains('volume=-5.00dB'));
      expect(superAf, contains('superequalizer=1b='));
      expect(superAf, contains('18b='));
    });
  });

  group('AbLoopState', () {
    test('requires B to be at least 250ms after A', () {
      const invalid = AbLoopState(
        pointA: Duration(seconds: 10),
        pointB: Duration(seconds: 10, milliseconds: 100),
      );
      expect(invalid.isReady, isFalse);

      const valid = AbLoopState(
        pointA: Duration(seconds: 10),
        pointB: Duration(seconds: 15),
        isActive: true,
      );
      expect(valid.isReady, isTrue);
    });
  });
}

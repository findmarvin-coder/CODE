import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ab_loop_state.dart';
import '../models/audio_track.dart';
import '../services/audiophile_audio_handler.dart';
import 'app_providers.dart';

final currentTrackProvider = StreamProvider<AudioTrack?>((ref) {
  return ref.watch(audioHandlerProvider).currentTrackSubject.stream;
});

final trackQueueProvider = StreamProvider<List<AudioTrack>>((ref) {
  return ref.watch(audioHandlerProvider).trackQueueSubject.stream;
});

final positionProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioHandlerProvider).positionSubject.stream;
});

final durationProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioHandlerProvider).durationSubject.stream;
});

final isPlayingProvider = StreamProvider<bool>((ref) {
  return ref.watch(audioHandlerProvider).playingSubject.stream;
});

final shuffleEnabledProvider = StreamProvider<bool>((ref) {
  return ref.watch(audioHandlerProvider).shuffleSubject.stream;
});

final repeatModeProvider = StreamProvider<RepeatModeOption>((ref) {
  return ref.watch(audioHandlerProvider).repeatSubject.stream;
});

final abLoopProvider = StreamProvider<AbLoopState>((ref) {
  return ref.watch(audioHandlerProvider).abLoopSubject.stream;
});

final outputDeviceProvider = StreamProvider<String>((ref) {
  return ref.watch(audioHandlerProvider).outputDeviceSubject.stream;
});

final activeFilterStatusProvider = StreamProvider<String>((ref) {
  return ref.watch(audioHandlerProvider).activeFilterStatusSubject.stream;
});

final waveformPeaksProvider =
    FutureProvider.family<List<double>, AudioTrack>((ref, track) async {
  return ref.watch(waveformServiceProvider).getOrExtractPeaks(track);
});

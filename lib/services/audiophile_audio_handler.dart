import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
// media_kit also exports an `AudioTrack`; hide it so ours from models/ is used.
import 'package:media_kit/media_kit.dart' hide AudioTrack;
import 'package:rxdart/rxdart.dart';

import '../models/ab_loop_state.dart';
import '../models/audio_track.dart';
import '../models/audiophile_settings.dart';
import '../models/custom_eq.dart';
import 'eq_filter_builder.dart';

enum RepeatModeOption {
  off,
  all,
  one,
}

class AudiophileAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  AudiophileAudioHandler() {
    _init();
  }

  static const _audioRouteChannel =
      MethodChannel('com.musiclibrary.app/audio_route');

  late final Player _player = Player(
    configuration: const PlayerConfiguration(
      title: 'Music Library',
      osc: false,
    ),
  );

  final BehaviorSubject<List<AudioTrack>> trackQueueSubject =
      BehaviorSubject<List<AudioTrack>>.seeded(const []);
  final BehaviorSubject<AudioTrack?> currentTrackSubject =
      BehaviorSubject<AudioTrack?>.seeded(null);
  final BehaviorSubject<Duration> positionSubject =
      BehaviorSubject<Duration>.seeded(Duration.zero);
  final BehaviorSubject<Duration> durationSubject =
      BehaviorSubject<Duration>.seeded(Duration.zero);
  final BehaviorSubject<bool> playingSubject =
      BehaviorSubject<bool>.seeded(false);
  final BehaviorSubject<bool> shuffleSubject =
      BehaviorSubject<bool>.seeded(false);
  final BehaviorSubject<RepeatModeOption> repeatSubject =
      BehaviorSubject<RepeatModeOption>.seeded(RepeatModeOption.off);
  final BehaviorSubject<AbLoopState> abLoopSubject =
      BehaviorSubject<AbLoopState>.seeded(AbLoopState.cleared);
  final BehaviorSubject<String> outputDeviceSubject =
      BehaviorSubject<String>.seeded('Device Speaker');
  final BehaviorSubject<String> activeFilterStatusSubject =
      BehaviorSubject<String>.seeded('DIRECT');

  final List<StreamSubscription<dynamic>> _subs = [];
  DateTime _lastLoopJumpAt = DateTime.fromMillisecondsSinceEpoch(0);
  void Function(AudioTrack track)? onTrackStarted;

  AudiophileSettings _settings = const AudiophileSettings();
  CustomEq? _activeEq;
  bool _eqEnabled = false;

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    // Pause cleanly if headphones/DAC are unplugged
    _subs.add(session.becomingNoisyEventStream.listen((_) {
      pause();
      refreshOutputDevice();
    }));

    _subs.add(session.interruptionEventStream.listen((event) {
      if (event.begin) {
        if (event.type == AudioInterruptionType.duck) {
          _player.setVolume(30.0);
        } else {
          pause();
        }
      } else {
        if (event.type == AudioInterruptionType.duck) {
          _player.setVolume(100.0);
        }
      }
    }));

    // Enable gapless audio playback in libmpv
    await _trySetMpvProperty('gapless-audio', 'yes');
    await _trySetMpvProperty('audio-pitch-correction', 'yes');

    _subs.add(_player.stream.playing.listen((isPlaying) {
      playingSubject.add(isPlaying);
      _broadcastPlaybackState();
    }));

    _subs.add(_player.stream.position.listen((pos) {
      positionSubject.add(pos);
      _handleAbLoopTick(pos);
      _broadcastPlaybackState();
    }));

    _subs.add(_player.stream.duration.listen((dur) {
      durationSubject.add(dur);
      final current = currentTrackSubject.valueOrNull;
      if (current != null && dur > Duration.zero) {
        mediaItem.add(_toMediaItem(current, overrideDuration: dur));
      }
    }));

    _subs.add(_player.stream.playlist.listen((playlist) {
      final tracks = trackQueueSubject.value;
      if (playlist.index >= 0 && playlist.index < tracks.length) {
        final track = tracks[playlist.index];
        final prev = currentTrackSubject.valueOrNull;
        if (prev?.id != track.id) {
          currentTrackSubject.add(track);
          // Clear A-B loop automatically when switching tracks
          abLoopSubject.add(AbLoopState.cleared);
          mediaItem.add(_toMediaItem(track));
          onTrackStarted?.call(track);
          if (_settings.pitchTuning.is432) {
            _rebuildLiveAudioChain();
          }
        }
      }
      _broadcastPlaybackState();
    }));

    _subs.add(_player.stream.completed.listen((completed) {
      if (completed) {
        _broadcastPlaybackState();
      }
    }));

    await refreshOutputDevice();
  }

  Future<bool> _trySetMpvProperty(String key, String value) async {
    try {
      final platform = _player.platform;
      if (platform is NativePlayer) {
        await platform.setProperty(key, value);
        return true;
      }
    } catch (e) {
      debugPrint('libmpv property "$key" failed: $e');
    }
    return false;
  }

  Future<void> refreshOutputDevice() async {
    try {
      final label = await _audioRouteChannel
          .invokeMethod<String>('getActiveOutputDevice');
      if (label != null && label.isNotEmpty) {
        outputDeviceSubject.add(label);
      }
    } catch (_) {
      // Non-Android or channel unavailable
    }
  }

  /// Refreshes in-memory queue & lock-screen MediaItem after custom artwork changes.
  void refreshTracksMetadata(List<AudioTrack> latestLibraryTracks) {
    final byId = {for (final t in latestLibraryTracks) t.id: t};
    final currentQueue = trackQueueSubject.value;
    if (currentQueue.isNotEmpty) {
      final updatedQueue =
          currentQueue.map((t) => byId[t.id] ?? t).toList();
      trackQueueSubject.add(updatedQueue);
      queue.add(updatedQueue.map(_toMediaItem).toList());
    }
    final active = currentTrackSubject.valueOrNull;
    if (active != null && byId.containsKey(active.id)) {
      final refreshed = byId[active.id]!;
      currentTrackSubject.add(refreshed);
      mediaItem.add(_toMediaItem(refreshed));
    }
  }

  /// Opens a gapless lossless queue directly in libmpv/FFmpeg.
  /// Supports FLAC, ALAC, WAV, AIFF, APE, WavPack, DSD, OGG, Opus, MP3, M4A natively.
  Future<void> playQueue(List<AudioTrack> tracks, {int initialIndex = 0}) async {
    if (tracks.isEmpty) return;
    final clampedIndex = initialIndex.clamp(0, tracks.length - 1);

    trackQueueSubject.add(List<AudioTrack>.from(tracks));
    queue.add(tracks.map(_toMediaItem).toList());
    abLoopSubject.add(AbLoopState.cleared);

    final selected = tracks[clampedIndex];
    currentTrackSubject.add(selected);
    mediaItem.add(_toMediaItem(selected));
    onTrackStarted?.call(selected);

    final medias = tracks.map((t) => Media(t.filePath)).toList();
    await _player.open(
      Playlist(medias, index: clampedIndex),
      play: true,
    );
    await refreshOutputDevice();
  }

  /// Applies a user-created 10-band Custom EQ live in real time via libmpv FFmpeg filters.
  Future<void> applyCustomEq(CustomEq? eq, {bool enabled = true}) async {
    _activeEq = eq;
    _eqEnabled = enabled;
    await _rebuildLiveAudioChain();
  }

  /// Applies Audiophile Settings (resampling, bit depth, ReplayGain, crossfeed, 432Hz,
  /// anti-clip limiter, gapless playback) directly to the live libmpv engine.
  Future<void> applyAudiophileSettings(
    AudiophileSettings settings, {
    CustomEq? activeEq,
    bool? eqEnabled,
  }) async {
    _settings = settings;
    if (activeEq != null) _activeEq = activeEq;
    if (eqEnabled != null) _eqEnabled = eqEnabled;

    await _trySetMpvProperty(
      'gapless-audio',
      settings.gaplessPlayback ? 'yes' : 'no',
    );
    await _trySetMpvProperty(
      'replaygain',
      settings.replayGainMode.mpvValue,
    );
    await _trySetMpvProperty(
      'audio-samplerate',
      (settings.sampleRateOverride.hz ?? 0).toString(),
    );
    await _trySetMpvProperty(
      'audio-format',
      settings.bitDepth.mpvFormat,
    );

    await _rebuildLiveAudioChain();
  }

  Future<void> _rebuildLiveAudioChain() async {
    final sourceSr =
        currentTrackSubject.valueOrNull?.telemetry.sampleRateHz ?? 44100;
    final hasEq = _eqEnabled && _activeEq != null && !_activeEq!.isFlat;

    final parametric = EqFilterBuilder.buildParametricFiltergraph(
      _activeEq,
      settings: _settings,
      sourceSampleRateHz: sourceSr,
      eqEnabled: _eqEnabled,
    );

    if (parametric.isEmpty) {
      await _trySetMpvProperty('af', '');
      activeFilterStatusSubject.add('DIRECT');
      return;
    }

    final ok = await _trySetMpvProperty('af', parametric);
    if (ok) {
      activeFilterStatusSubject.add(_composeFilterStatusLabel(hasEq));
      return;
    }

    // Fallback for slim Android libmpv builds missing `equalizer` or `bs2b`
    final superEq = EqFilterBuilder.buildSuperEqualizerFiltergraph(
      _activeEq,
      eqEnabled: _eqEnabled,
    );
    final fallbackOk = await _trySetMpvProperty('af', superEq);
    activeFilterStatusSubject.add(
      fallbackOk && superEq.isNotEmpty ? _composeFilterStatusLabel(hasEq) : 'DIRECT',
    );
  }

  String _composeFilterStatusLabel(bool hasEq) {
    final tags = <String>[];
    if (hasEq && _activeEq != null) tags.add('EQ · ${_activeEq!.name}');
    if (_settings.crossfeedLevel != CrossfeedLevel.off) {
      tags.add('BS2B ${_settings.crossfeedLevel.label}');
    }
    if (_settings.pitchTuning.is432) tags.add('432Hz');
    return tags.isEmpty ? 'DSP' : tags.join(' · ');
  }

  // ---------------- TRANSPORT CONTROLS ----------------

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    abLoopSubject.add(AbLoopState.cleared);
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => _player.next();

  @override
  Future<void> skipToPrevious() async {
    if (positionSubject.value > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
    } else {
      await _player.previous();
    }
  }

  @override
  Future<void> skipToQueueItem(int index) => _player.jump(index);

  Future<void> toggleShuffle() async {
    final next = !shuffleSubject.value;
    shuffleSubject.add(next);
    await _player.setShuffle(next);
  }

  Future<void> cycleRepeatMode() async {
    final next = switch (repeatSubject.value) {
      RepeatModeOption.off => RepeatModeOption.all,
      RepeatModeOption.all => RepeatModeOption.one,
      RepeatModeOption.one => RepeatModeOption.off,
    };
    repeatSubject.add(next);
    final mode = switch (next) {
      RepeatModeOption.off => PlaylistMode.none,
      RepeatModeOption.all => PlaylistMode.loop,
      RepeatModeOption.one => PlaylistMode.single,
    };
    await _player.setPlaylistMode(mode);
  }

  // ---------------- A-B LOOP ENGINE ----------------

  void setLoopPointA([Duration? explicit]) {
    final pos = explicit ?? positionSubject.value;
    final current = abLoopSubject.value;
    final clearB = current.pointB != null && current.pointB! <= pos;
    abLoopSubject.add(
      current.copyWith(
        pointA: pos,
        clearB: clearB,
        isActive: clearB ? false : current.isActive,
      ),
    );
  }

  void setLoopPointB([Duration? explicit]) {
    final pos = explicit ?? positionSubject.value;
    final current = abLoopSubject.value;
    final a = current.pointA ?? Duration.zero;
    if (pos <= a + const Duration(milliseconds: 250)) return;
    abLoopSubject.add(
      current.copyWith(
        pointA: a,
        pointB: pos,
        isActive: true,
      ),
    );
  }

  void toggleAbLoop() {
    final current = abLoopSubject.value;
    if (!current.isReady) return;
    abLoopSubject.add(current.copyWith(isActive: !current.isActive));
  }

  void clearAbLoop() {
    abLoopSubject.add(AbLoopState.cleared);
  }

  void _handleAbLoopTick(Duration pos) {
    final loop = abLoopSubject.value;
    if (!loop.isActive || !loop.isReady) return;
    if (pos >= loop.pointB!) {
      final now = DateTime.now();
      if (now.difference(_lastLoopJumpAt) > const Duration(milliseconds: 180)) {
        _lastLoopJumpAt = now;
        _player.seek(loop.pointA!);
      }
    }
  }

  // ---------------- MEDIASESSION SYNC ----------------

  MediaItem _toMediaItem(AudioTrack track, {Duration? overrideDuration}) {
    return MediaItem(
      id: track.id,
      title: track.title,
      artist: track.artist,
      album: track.effectiveAlbum,
      genre: track.effectiveGenre,
      duration: overrideDuration ?? track.duration,
      artUri: track.coverPath != null ? Uri.file(track.coverPath!) : null,
      extras: {
        'filePath': track.filePath,
        'telemetry': track.telemetry.badgeSummary,
      },
    );
  }

  void _broadcastPlaybackState() {
    final playing = _player.state.playing;
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: currentTrackSubject.valueOrNull == null
            ? AudioProcessingState.idle
            : AudioProcessingState.ready,
        playing: playing,
        updatePosition: positionSubject.value,
        bufferedPosition: durationSubject.value,
        queueIndex: _player.state.playlist.index,
      ),
    );
  }

  @override
  Future<void> onTaskRemoved() async {
    await stop();
    for (final s in _subs) {
      await s.cancel();
    }
    await _player.dispose();
  }
}

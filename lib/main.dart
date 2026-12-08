import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';

import 'providers/app_providers.dart';
import 'providers/equalizer_provider.dart';
import 'providers/library_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/main_shell_screen.dart';
import 'services/audiophile_audio_handler.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Draw the Nocturne chassis behind transparent Android status/navigation bars.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Initialize FFmpeg / libmpv audio engine
  MediaKit.ensureInitialized();

  // Initialize background Android MediaSession service
  final audioHandler = await AudioService.init(
    builder: () => AudiophileAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.musiclibrary.app.channel.audio',
      androidNotificationChannelName: 'Music Library Playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        audioHandlerProvider.overrideWithValue(audioHandler),
      ],
      child: const MusicLibraryApp(),
    ),
  );
}

class MusicLibraryApp extends ConsumerStatefulWidget {
  const MusicLibraryApp({super.key});

  @override
  ConsumerState<MusicLibraryApp> createState() => _MusicLibraryAppState();
}

class _MusicLibraryAppState extends ConsumerState<MusicLibraryApp> {
  @override
  void initState() {
    super.initState();
    // Bootstrap persisted Audiophile DSP settings & custom EQ into audio handler
    ref.read(equalizerProvider);
    ref.read(audiophileSettingsProvider);
    // Wire playback events into SQLite history so the Home tab's "Recently Played" stays live
    final handler = ref.read(audioHandlerProvider);
    handler.onTrackStarted = (track) {
      ref.read(libraryProvider.notifier).markTrackPlayed(track.id);
    };
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Music Library',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: themeMode,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
            statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarIconBrightness:
                isDark ? Brightness.light : Brightness.dark,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const MainShellScreen(),
    );
  }
}

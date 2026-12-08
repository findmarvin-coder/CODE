# Music Library

Native Android Audiophile Music Player & FFmpeg DSP Studio built with **Flutter**, **`media_kit`** (`libmpv` / FFmpeg live lossless engine), **`audio_service`**, and **`ffmpeg_kit_flutter_new_audio`**.

## Key Features
- **Universal Lossless Playback (`media_kit` / FFmpeg):** Plays **FLAC, ALAC, WAV, AIFF, APE, WavPack (`.wv`), DSD (`.dsf`/`.dff`), MP3, M4A, OGG, and Opus** natively with gapless queue playback, A-B looping, and Android lock-screen / headset controls.
- **6 Library Views:** **Home**, **Album Artist**, **Album**, **Songs**, **Year**, and **Genre**, backed by `FFprobeKit` stream/tag extraction, embedded cover-art caching, and SQLite indexing.
- **Custom 10-Band Parametric Equalizer:** Create, edit, select, and delete your own custom EQs (no hardcoded presets) with automatic clip-protection preamp, look-ahead peak limiter, and real-time biquad curve visualization.
- **24-Bit Lossless Mastering Export:** Export any track (direct or with your active custom EQ baked in) as **24-bit FLAC** or **24-bit PCM WAV** via `FFmpegKit`.
- **Light & Dark Studio Appearance:** Switch between **Light Mode**, **Dark Mode**, and **System Default** in Settings.

## Design: Nocturne Editorial
The Android UI mirrors the web prototype's *Nocturne Editorial* direction.
- **Palette** (`lib/theme/app_theme.dart`): ink-plum chassis, parchment text, coral controls; a warm parchment light mode.
- **Typography:** Times New Roman–style serif via **Tinos** and Courier New–style mono via **Cousine** (metric-compatible Google Fonts, since Android ships neither font).
- **Now Playing:** spinning vinyl artwork (`lib/widgets/vinyl_artwork.dart`), italic serif titles, coral play disc, "Up next" peek card.
- **Cover art:** embedded artwork extracted by FFprobe; songs without it get a generated orbit cover (`NocturneFallbackArtPainter`).
- **Shell:** floating labelled navigation dock, editorial Library home with category cards, Discover search header.
- **Android native:** splash and window colours in `android/app/src/main/res/values{,-night}/` (`colors.xml`, `styles.xml`, `drawable/launch_background.xml`); edge-to-edge system bars from `lib/main.dart`.

## Running on Android
1. Ensure Flutter SDK (3.22+ / Dart 3.4+) and Android SDK 35 are installed.
2. In this folder, run:
   ```bash
   flutter create --platforms=android . --org com.musiclibrary --project-name music_library
   ```
   *(Skip overwriting existing `android/app/build.gradle.kts`, `AndroidManifest.xml`, `MainActivity.kt`, and `pubspec.yaml`—only use this if you need Flutter to generate Gradle wrapper scripts `android/gradlew`.)*
3. Fetch packages and launch on an Android device:
   ```bash
   flutter pub get
   flutter test
   flutter run
   ```

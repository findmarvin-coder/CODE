enum ExportFormat {
  flac24,
  wav24,
  mp3320,
}

extension ExportFormatX on ExportFormat {
  String get label => switch (this) {
        ExportFormat.flac24 => 'FLAC 24-bit',
        ExportFormat.wav24 => 'WAV',
        ExportFormat.mp3320 => 'MP3 320k',
      };

  String get extension => switch (this) {
        ExportFormat.flac24 => 'flac',
        ExportFormat.wav24 => 'wav',
        ExportFormat.mp3320 => 'mp3',
      };

  String get description => switch (this) {
        ExportFormat.flac24 =>
          'Lossless compressed 24-bit FLAC with metadata & cover art',
        ExportFormat.wav24 =>
          'Uncompressed 24-bit PCM WAV (RF64-safe) preserving sample rate',
        ExportFormat.mp3320 =>
          'High-bitrate 320 kbps CBR MP3 (LAME) for universal playback',
      };
}

enum ExportStatus {
  idle,
  running,
  completed,
  cancelled,
  failed,
}

class ExportJobState {
  const ExportJobState({
    this.status = ExportStatus.idle,
    this.progress = 0.0,
    this.outputPath,
    this.errorMessage,
    this.sessionId,
  });

  final ExportStatus status;
  final double progress;
  final String? outputPath;
  final String? errorMessage;
  final int? sessionId;

  ExportJobState copyWith({
    ExportStatus? status,
    double? progress,
    String? outputPath,
    String? errorMessage,
    int? sessionId,
  }) {
    return ExportJobState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      outputPath: outputPath ?? this.outputPath,
      errorMessage: errorMessage ?? this.errorMessage,
      sessionId: sessionId ?? this.sessionId,
    );
  }
}

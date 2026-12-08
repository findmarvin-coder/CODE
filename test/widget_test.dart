import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_library/models/stream_telemetry.dart';

void main() {
  testWidgets('StreamTelemetry formats Hi-Res lossless badge cleanly',
      (WidgetTester tester) async {
    const telemetry = StreamTelemetry(
      codec: 'flac',
      sampleRateHz: 96000,
      bitDepth: 24,
      bitrateKbps: 2840,
      channels: 2,
      channelLayout: 'stereo',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(telemetry.fullTelemetry),
          ),
        ),
      ),
    );

    expect(telemetry.isLossless, isTrue);
    expect(telemetry.qualityTier, AudioQualityTier.hiRes);
    expect(find.textContaining('FLAC'), findsOneWidget);
    expect(find.textContaining('96 kHz'), findsOneWidget);
    expect(find.textContaining('24-bit'), findsOneWidget);
  });
}

import 'dart:convert';
import 'dart:math' as math;

import 'eq_band.dart';

/// User-created 10-band Parametric Equalizer profile.
/// There are intentionally no hardcoded presets — users create, edit, and delete their own EQs.
class CustomEq {
  const CustomEq({
    required this.id,
    required this.name,
    required this.bands,
    this.manualPreampDb = 0.0,
    this.autoPreampEnabled = true,
    this.limiterEnabled = true,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final List<EqBand> bands;
  final double manualPreampDb;
  final bool autoPreampEnabled;
  final bool limiterEnabled;
  final int createdAtMs;
  final int updatedAtMs;

  double get maxBandBoostDb {
    double peak = 0.0;
    for (final band in bands) {
      if (band.gainDb > peak) peak = band.gainDb;
    }
    return peak;
  }

  /// Automatic clip-protection headroom:
  /// attenuates signal by the maximum positive EQ boost plus a 1.0 dB safety margin.
  double get autoPreampDb {
    final boost = maxBandBoostDb;
    if (boost <= 0.01) return 0.0;
    return -(boost + 1.0);
  }

  double get effectivePreampDb {
    final base = autoPreampEnabled ? autoPreampDb : 0.0;
    return (base + manualPreampDb).clamp(-18.0, 6.0);
  }

  bool get isFlat =>
      bands.every((b) => b.gainDb.abs() < 0.05) &&
      manualPreampDb.abs() < 0.05;

  bool get hasClippingRisk =>
      !autoPreampEnabled && (maxBandBoostDb + manualPreampDb) > 0.5;

  /// Compute approximate combined magnitude response (dB) at frequency [freqHz]
  /// for rendering the live parametric curve above the 10 faders.
  double responseAtFrequency(double freqHz) {
    double sumDb = 0.0;
    for (final band in bands) {
      if (band.gainDb.abs() < 0.01) continue;
      final octaves = math.log(freqHz / band.frequencyHz) / math.ln2;
      final bw = 1.0 / (band.qFactor * 0.72);
      final bell = math.exp(-0.5 * math.pow(octaves / bw, 2));
      sumDb += band.gainDb * bell;
    }
    return sumDb;
  }

  CustomEq copyWith({
    String? id,
    String? name,
    List<EqBand>? bands,
    double? manualPreampDb,
    bool? autoPreampEnabled,
    bool? limiterEnabled,
    int? createdAtMs,
    int? updatedAtMs,
  }) {
    return CustomEq(
      id: id ?? this.id,
      name: name ?? this.name,
      bands: bands ?? this.bands,
      manualPreampDb: manualPreampDb ?? this.manualPreampDb,
      autoPreampEnabled: autoPreampEnabled ?? this.autoPreampEnabled,
      limiterEnabled: limiterEnabled ?? this.limiterEnabled,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'bands_json': jsonEncode(bands.map((b) => b.toJson()).toList()),
        'manual_preamp_db': manualPreampDb,
        'auto_preamp_enabled': autoPreampEnabled ? 1 : 0,
        'limiter_enabled': limiterEnabled ? 1 : 0,
        'created_at_ms': createdAtMs,
        'updated_at_ms': updatedAtMs,
      };

  factory CustomEq.fromMap(Map<String, Object?> map) {
    final decoded =
        jsonDecode(map['bands_json'] as String) as List<dynamic>;
    return CustomEq(
      id: map['id'] as String,
      name: map['name'] as String,
      bands: decoded
          .map((e) => EqBand.fromJson(e as Map<String, dynamic>))
          .toList(),
      manualPreampDb: (map['manual_preamp_db'] as num?)?.toDouble() ?? 0.0,
      autoPreampEnabled: (map['auto_preamp_enabled'] as int? ?? 1) == 1,
      limiterEnabled: (map['limiter_enabled'] as int? ?? 1) == 1,
      createdAtMs: (map['created_at_ms'] as int?) ?? 0,
      updatedAtMs: (map['updated_at_ms'] as int?) ?? 0,
    );
  }

  factory CustomEq.emptyDraft() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return CustomEq(
      id: 'draft',
      name: 'Unsaved Curve',
      bands: EqBand.flatBands(),
      manualPreampDb: 0.0,
      autoPreampEnabled: true,
      limiterEnabled: true,
      createdAtMs: now,
      updatedAtMs: now,
    );
  }
}

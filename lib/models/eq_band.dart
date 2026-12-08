class EqBand {
  const EqBand({
    required this.frequencyHz,
    required this.gainDb,
    this.qFactor = 1.414,
  });

  final double frequencyHz;
  final double gainDb;
  final double qFactor;

  static const double minGainDb = -12.0;
  static const double maxGainDb = 12.0;

  /// Standard ISO 10-band octave centers.
  static const List<double> isoFrequencies = [
    31.25,
    62.5,
    125.0,
    250.0,
    500.0,
    1000.0,
    2000.0,
    4000.0,
    8000.0,
    16000.0,
  ];

  static List<EqBand> flatBands() {
    return isoFrequencies
        .map((f) => EqBand(frequencyHz: f, gainDb: 0.0))
        .toList();
  }

  String get shortLabel {
    if (frequencyHz <= 0) return 'Pre';
    if (frequencyHz >= 1000) {
      final k = frequencyHz / 1000.0;
      return k == k.roundToDouble() ? '${k.round()}k' : '${k}k';
    }
    if (frequencyHz == 31.25) return '31';
    if (frequencyHz == 62.5) return '62';
    return frequencyHz.round().toString();
  }

  EqBand copyWith({
    double? frequencyHz,
    double? gainDb,
    double? qFactor,
  }) {
    return EqBand(
      frequencyHz: frequencyHz ?? this.frequencyHz,
      gainDb: (gainDb ?? this.gainDb).clamp(minGainDb, maxGainDb),
      qFactor: qFactor ?? this.qFactor,
    );
  }

  Map<String, dynamic> toJson() => {
        'f': frequencyHz,
        'g': gainDb,
        'q': qFactor,
      };

  factory EqBand.fromJson(Map<String, dynamic> json) => EqBand(
        frequencyHz: (json['f'] as num).toDouble(),
        gainDb: (json['g'] as num).toDouble().clamp(minGainDb, maxGainDb),
        qFactor: (json['q'] as num?)?.toDouble() ?? 1.414,
      );
}

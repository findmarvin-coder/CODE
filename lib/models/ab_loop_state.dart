class AbLoopState {
  const AbLoopState({
    this.pointA,
    this.pointB,
    this.isActive = false,
  });

  final Duration? pointA;
  final Duration? pointB;
  final bool isActive;

  bool get isReady =>
      pointA != null &&
      pointB != null &&
      pointB! > pointA! + const Duration(milliseconds: 250);

  AbLoopState copyWith({
    Duration? pointA,
    Duration? pointB,
    bool? isActive,
    bool clearA = false,
    bool clearB = false,
  }) {
    return AbLoopState(
      pointA: clearA ? null : (pointA ?? this.pointA),
      pointB: clearB ? null : (pointB ?? this.pointB),
      isActive: isActive ?? this.isActive,
    );
  }

  static const cleared = AbLoopState();
}

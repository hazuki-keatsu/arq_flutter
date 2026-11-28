class Transmission {
  Transmission(
    this.id,
    this.frame,
    this.ack,
    this.start,
    this.end, {
    required this.sequenceSpace,
    this.repeat = false,
    this.nak = false,
    this.payload,
  });
  final int id;
  final int frame;
  final bool ack;
  final double start;
  double end;
  final bool repeat;
  final bool nak;
  final int? payload;
  bool delayed = false;
  final List<(double, double)> _positions = [];
  Iterable<(double, double)> get positions => _positions;
  final int sequenceSpace;
  double? droppedAt;
  bool delivered = false;
  int get sequence => frame % sequenceSpace;
  double progressAt(double time) {
    var anchorTime = start;
    var anchorProgress = 0.0;
    for (final (pointTime, pointProgress) in _positions) {
      if (pointTime > time) {
        return anchorProgress +
            (pointProgress - anchorProgress) *
                ((time - anchorTime) / (pointTime - anchorTime)).clamp(
                  0.0,
                  1.0,
                );
      }
      anchorTime = pointTime;
      anchorProgress = pointProgress;
    }
    return anchorProgress +
        (1 - anchorProgress) *
            ((time - anchorTime) / (end - anchorTime)).clamp(0.0, 1.0);
  }

  void postpone(double time, double seconds) {
    _positions.add((time, progressAt(time)));
    end += seconds;
    delayed = true;
  }

  bool activeAt(double time) =>
      droppedAt == null && !delivered && time >= start && time < end;
}

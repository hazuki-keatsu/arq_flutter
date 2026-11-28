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
  });
  final int id;
  final int frame;
  final bool ack;
  final double start;
  final double end;
  final bool repeat;
  final bool nak;
  final int sequenceSpace;
  double? droppedAt;
  bool delivered = false;
  int get sequence => frame % sequenceSpace;
  bool activeAt(double time) =>
      droppedAt == null && !delivered && time >= start && time < end;
}

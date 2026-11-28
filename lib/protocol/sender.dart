import 'protocol.dart';

class Sender {
  Sender(this.protocol);

  final ArqProtocol protocol;
  int base = 0;
  int next = 0;
  final Set<int> acknowledged = {};
  final Map<int, double> deadlines = {};
  final Set<int> sent = {};

  void onSent(int frame, double time, double timeout) =>
      protocol.sent(this, frame, time, timeout);

  void onAck(int frame, double time, double timeout) =>
      protocol.acknowledge(this, frame, time, timeout);

  void onTimeout(
    int frame,
    void Function(int) resend,
    void Function(int) scheduleResend,
  ) => protocol.timedOut(this, frame, resend, scheduleResend);
}

import 'cumulative_protocol.dart';
import 'sender.dart';

class GoBackNProtocol extends CumulativeProtocol {
  const GoBackNProtocol({this.window = 4, this.sequenceSpace = 8});

  @override
  final int window;

  @override
  final int sequenceSpace;

  @override
  void timedOut(
    Sender sender,
    int frame,
    void Function(int) resend,
    void Function(int) scheduleResend,
  ) {
    for (var i = sender.base; i != sender.next; i = (i + 1) % sequenceSpace) {
      if (sender.sent.contains(i)) scheduleResend(i);
    }
  }
}

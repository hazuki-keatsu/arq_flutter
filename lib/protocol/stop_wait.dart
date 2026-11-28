import 'cumulative_protocol.dart';
import 'sender.dart';

class StopWaitProtocol extends CumulativeProtocol {
  const StopWaitProtocol();

  @override
  int get window => 1;

  @override
  int get sequenceSpace => 2;

  @override
  void timedOut(
    Sender sender,
    int frame,
    void Function(int) resend,
    void Function(int) scheduleResend,
  ) {
    resend(frame);
  }
}

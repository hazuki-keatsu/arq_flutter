import 'protocol.dart';
import 'receiver.dart';
import 'sender.dart';

class SelectiveRepeatProtocol implements ArqProtocol {
  const SelectiveRepeatProtocol({this.window = 4, this.sequenceSpace = 8});

  @override
  final int window;

  @override
  final int sequenceSpace;

  @override
  void sent(Sender sender, int frame, double time, double timeout) {
    sender.deadlines[frame] = time + timeout;
  }

  @override
  void acknowledge(Sender sender, int frame, double time, double timeout) {
    while (sender.base < frame) {
      sender.deadlines.remove(sender.base);
      sender.sent.remove(sender.base);
      sender.base++;
    }
  }

  @override
  void receive(
    Receiver receiver,
    int frame,
    void Function(int) ack,
    void Function(int) nak,
    void Function(String) log,
  ) {
    if (frame >= receiver.expected && frame < receiver.expected + window) {
      if (receiver.buffer.add(frame)) log('缓存数据帧 ${frame % sequenceSpace}');
      var delivered = false;
      while (receiver.buffer.remove(receiver.expected)) {
        receiver.delivered.add(receiver.expected);
        log('按序交付数据帧 ${receiver.expected % sequenceSpace}');
        receiver.expected++;
        delivered = true;
      }
      if (delivered) {
        receiver.nakSent = false;
        ack(receiver.expected);
      }
      if (receiver.buffer.isNotEmpty && !receiver.nakSent) {
        nak(receiver.expected);
        receiver.nakSent = true;
      }
    } else if (frame < receiver.expected &&
        frame >= receiver.expected - window) {
      log('重复帧 ${frame % sequenceSpace}，再次确认');
      ack(receiver.expected);
    } else {
      log('帧 ${frame % sequenceSpace} 不在接收窗口，丢弃');
    }
  }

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

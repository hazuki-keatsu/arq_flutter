import 'protocol.dart';
import 'receiver.dart';
import 'sender.dart';

abstract class CumulativeProtocol implements ArqProtocol {
  const CumulativeProtocol();

  @override
  void sent(Sender sender, int frame, double time, double timeout) {
    if (frame == sender.base && !sender.deadlines.containsKey(frame)) {
      sender.deadlines[frame] = time + timeout;
    }
  }

  @override
  void acknowledge(Sender sender, int frame, double time, double timeout) {
    sender.deadlines.clear();
    for (var i = sender.base; i < frame; i++) {
      sender.sent.remove(i);
    }
    sender.base = frame;
    if (sender.sent.contains(sender.base)) {
      sender.deadlines[sender.base] = time + timeout;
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
    if (frame == receiver.expected) {
      receiver.delivered.add(frame);
      receiver.expected++;
      log('按序交付数据帧 ${frame % sequenceSpace}');
      ack(receiver.expected);
    } else {
      log('帧 ${frame % sequenceSpace} 失序或重复，丢弃');
      if (frame < receiver.expected) ack(receiver.expected);
    }
  }
}

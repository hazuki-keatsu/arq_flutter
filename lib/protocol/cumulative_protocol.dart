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
    while (sender.base != frame) {
      sender.sent.remove(sender.base);
      sender.payloads.remove(sender.base);
      sender.acknowledged++;
      sender.base = (sender.base + 1) % sequenceSpace;
    }
    if (sender.sent.contains(sender.base)) {
      sender.deadlines[sender.base] = time + timeout;
    }
  }

  @override
  void receive(
    Receiver receiver,
    int frame,
    int payload,
    void Function(int) ack,
    void Function(int) nak,
    void Function(String) log,
  ) {
    if (frame == receiver.expected) {
      receiver.delivered.add(payload);
      receiver.expected = (receiver.expected + 1) % sequenceSpace;
      log('按序交付数据帧 ${frame % sequenceSpace}');
      ack(receiver.expected);
    } else {
      log('帧 ${frame % sequenceSpace} 失序或重复，丢弃');
      ack(receiver.expected);
    }
  }
}

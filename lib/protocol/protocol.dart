import 'receiver.dart';
import 'sender.dart';

enum Protocol { stopWait, goBackN, selectiveRepeat }

extension ProtocolDetails on Protocol {
  String get label => switch (this) {
    Protocol.stopWait => '停止等待',
    Protocol.goBackN => '返回 N 帧',
    Protocol.selectiveRepeat => '选择性重复',
  };
}

abstract class ArqProtocol {
  int get window;
  int get sequenceSpace;
  void sent(Sender sender, int frame, double time, double timeout);
  void acknowledge(Sender sender, int frame, double time, double timeout);
  void receive(
    Receiver receiver,
    int frame,
    int payload,
    void Function(int) ack,
    void Function(int) nak,
    void Function(String) log,
  );
  void timedOut(
    Sender sender,
    int frame,
    void Function(int) resend,
    void Function(int) scheduleResend,
  );
}

int sequenceDistance(int from, int to, int space) =>
    (to - from + space) % space;

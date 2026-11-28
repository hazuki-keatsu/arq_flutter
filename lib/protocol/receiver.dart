import 'protocol.dart';

class Receiver {
  Receiver(this.protocol);

  final ArqProtocol protocol;
  int expected = 0;
  bool nakSent = false;
  final Map<int, int> buffer = {};
  final List<int> delivered = [];

  void onData(
    int frame,
    int payload,
    void Function(int) ack,
    void Function(int) nak,
    void Function(String) log,
  ) => protocol.receive(this, frame, payload, ack, nak, log);
}

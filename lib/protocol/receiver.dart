import 'protocol.dart';

class Receiver {
  Receiver(this.protocol);

  final ArqProtocol protocol;
  int expected = 0;
  bool nakSent = false;
  final Set<int> buffer = {};
  final List<int> delivered = [];

  void onData(
    int frame,
    void Function(int) ack,
    void Function(int) nak,
    void Function(String) log,
  ) => protocol.receive(this, frame, ack, nak, log);
}

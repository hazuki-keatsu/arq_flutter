import 'protocol.dart';

class Receiver {
  Receiver(this.protocol);

  final ArqProtocol protocol;
  int expected = 0;
  final Set<int> buffer = {};
  final List<int> delivered = [];

  void onData(int frame, void Function(int) ack, void Function(String) log) =>
      protocol.receive(this, frame, ack, log);
}

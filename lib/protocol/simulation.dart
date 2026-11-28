import 'dart:math' as math;

import 'protocol.dart';
import 'settings.dart';
import 'stop_wait.dart';
import 'go_back_n.dart';
import 'selective_repeat.dart';
import 'receiver.dart';
import 'sender.dart';
import 'transmission.dart';

class _ScheduledSend {
  _ScheduledSend(this.frame, this.time, this.repeat);
  final int frame;
  final double time;
  final bool repeat;
}

class ArqSimulation {
  ArqSimulation(this.protocol, {ExperimentSettings? settings})
    : settings = settings ?? ExperimentSettings.defaults(protocol) {
    final error = this.settings.validate(protocol);
    if (error != null) throw ArgumentError(error);
    final implementation = switch (protocol) {
      Protocol.stopWait => const StopWaitProtocol(),
      Protocol.goBackN => GoBackNProtocol(
        window: this.settings.window,
        sequenceSpace: this.settings.sequenceSpace,
      ),
      Protocol.selectiveRepeat => SelectiveRepeatProtocol(
        window: this.settings.window,
        sequenceSpace: this.settings.sequenceSpace,
      ),
    };
    sender = Sender(implementation);
    receiver = Receiver(implementation);
    _log('准备就绪，点击开始发送数据帧');
  }
  static const double travelTime = 2.0;
  static const double sendInterval = 0.65;
  final Protocol protocol;
  final ExperimentSettings settings;
  late final Sender sender;
  late final Receiver receiver;
  final List<Transmission> transmissions = [];
  final List<String> log = [];
  final List<_ScheduledSend> _scheduled = [];
  double time = 0;
  double _nextSendTime = 0;
  bool started = false;
  int _id = 0;

  bool get complete => sender.base == settings.totalFrames;
  void start() {
    if (started) return;
    started = true;
    _log('开始传输，共 ${settings.totalFrames} 帧');
    _fillWindow();
    advanceTo(time);
  }

  void _log(String message) =>
      log.insert(0, '${time.toStringAsFixed(1)}s  $message');

  void _fillWindow() {
    while (sender.next < settings.totalFrames &&
        sender.next < sender.base + sender.protocol.window) {
      final frame = sender.next++;
      final at = math.max(time, _nextSendTime);
      _scheduled.add(_ScheduledSend(frame, at, false));
      _nextSendTime = at + sendInterval;
    }
  }

  void _send(int frame, {bool repeat = false}) {
    sender.sent.add(frame);
    transmissions.add(
      Transmission(
        _id++,
        frame,
        false,
        time,
        time + travelTime,
        sequenceSpace: sender.protocol.sequenceSpace,
        repeat: repeat,
      ),
    );
    sender.onSent(frame, time, settings.timeout);
    _log(
      '${repeat ? '重传' : '发送'}数据帧 ${frame % sender.protocol.sequenceSpace}（#${frame + 1}）',
    );
  }

  void _ack(int frame, {bool nak = false}) {
    transmissions.add(
      Transmission(
        _id++,
        frame,
        true,
        time,
        time + travelTime,
        sequenceSpace: sender.protocol.sequenceSpace,
        nak: nak,
      ),
    );
    _log(
      '发送${nak ? '否认 NAK' : '确认 ACK'} ${frame % sender.protocol.sequenceSpace}',
    );
  }

  void _receiveData(int frame) {
    _log('数据帧 ${frame % sender.protocol.sequenceSpace} 到达接收方');
    receiver.onData(frame, _ack, (frame) => _ack(frame, nak: true), _log);
  }

  void _receiveAck(int frame) {
    _log('确认 ACK ${frame % sender.protocol.sequenceSpace} 到达发送方');
    if (frame <= sender.base ||
        frame > sender.next ||
        !sender.sent.contains(frame - 1)) {
      _log('确认已过期或不在发送窗口');
      return;
    }
    sender.onAck(frame, time, settings.timeout);
    _fillWindow();
    if (complete) _log('全部数据已确认，传输完成');
  }

  void _receiveNak(int frame) {
    _log('否认 NAK ${frame % sender.protocol.sequenceSpace} 到达发送方');
    if (frame >= sender.base && sender.sent.contains(frame)) {
      _send(frame, repeat: true);
    }
  }

  void _onTimeout(int frame) {
    sender.deadlines.remove(frame);
    _log('数据帧 ${frame % sender.protocol.sequenceSpace} 超时');
    sender.onTimeout(frame, (frame) => _send(frame, repeat: true), (frame) {
      final at = math.max(time, _nextSendTime);
      _scheduled.add(_ScheduledSend(frame, at, true));
      _nextSendTime = at + sendInterval;
    });
  }

  bool drop(Transmission transmission) {
    if (!transmission.activeAt(time)) return false;
    transmission.droppedAt = time;
    _log(
      '手动丢弃${transmission.nak
          ? '否认 NAK'
          : transmission.ack
          ? '确认 ACK'
          : '数据帧'} ${transmission.sequence}',
    );
    return true;
  }

  double? get nextEventTime {
    double? next;
    void consider(double value) {
      if (next == null || value < next!) next = value;
    }

    for (final item in _scheduled) {
      consider(item.time);
    }
    for (final item in transmissions) {
      if (!item.delivered && item.droppedAt == null) consider(item.end);
    }
    for (final deadline in sender.deadlines.values) {
      consider(deadline);
    }
    return next;
  }

  void step() {
    if (!started) start();
    final next = nextEventTime;
    if (next != null) advanceTo(next);
  }

  void advanceTo(double target) {
    if (!started || target < time) return;
    while (true) {
      final next = nextEventTime;
      if (next == null || next > target + 1e-9) break;
      time = next;
      // Arrivals precede timeouts at the same simulated instant.
      final arrivals = transmissions
          .where(
            (t) => !t.delivered && t.droppedAt == null && t.end <= time + 1e-9,
          )
          .toList();
      for (final item in arrivals) {
        item.delivered = true;
        if (item.nak) {
          _receiveNak(item.frame);
        } else if (item.ack) {
          _receiveAck(item.frame);
        } else {
          _receiveData(item.frame);
        }
      }
      final due = sender.deadlines.entries
          .where((e) => e.value <= time + 1e-9)
          .map((e) => e.key)
          .toList();
      for (final frame in due) {
        _onTimeout(frame);
      }
      final sends = _scheduled.where((s) => s.time <= time + 1e-9).toList();
      _scheduled.removeWhere((s) => s.time <= time + 1e-9);
      for (final item in sends) {
        if (item.frame >= sender.base) {
          _send(item.frame, repeat: item.repeat);
        }
      }
    }
    time = target;
  }
}

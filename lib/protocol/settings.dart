import 'protocol.dart';

class ExperimentSettings {
  const ExperimentSettings({
    required this.sequenceSpace,
    required this.totalFrames,
    required this.timeout,
    required this.window,
  });

  factory ExperimentSettings.defaults(Protocol protocol) => ExperimentSettings(
    sequenceSpace: protocol == Protocol.stopWait ? 2 : 8,
    totalFrames: 16,
    timeout: 7,
    window: protocol == Protocol.stopWait ? 1 : 4,
  );

  final int sequenceSpace;
  final int totalFrames;
  final double timeout;
  final int window;

  String? validate(Protocol protocol) {
    if (sequenceSpace < 2 || sequenceSpace > 256) return '序号范围应为 0–1 至 0–255';
    if (totalFrames < 1 || totalFrames > 1000) return '总帧数应为 1–1000';
    if (!timeout.isFinite || timeout < 0.5 || timeout > 120) {
      return '超时时间应为 0.5–120 秒';
    }
    if (window < 1) return '窗口大小至少为 1';
    if (protocol == Protocol.stopWait && (sequenceSpace != 2 || window != 1)) {
      return '停止等待的序号范围固定为 0–1，窗口大小固定为 1';
    }
    if (protocol == Protocol.goBackN && window >= sequenceSpace) {
      return '返回 N 帧的窗口大小必须小于序号空间';
    }
    if (protocol == Protocol.selectiveRepeat && window * 2 > sequenceSpace) {
      return '选择性重复的窗口大小不能超过序号空间的一半';
    }
    return null;
  }
}

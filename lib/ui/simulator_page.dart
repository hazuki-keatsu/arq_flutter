import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../arq.dart';
import 'colors.dart';
import 'timeline_painter.dart';

class SimulatorPage extends StatefulWidget {
  const SimulatorPage({super.key});
  @override
  State<SimulatorPage> createState() => _SimulatorPageState();
}

class _SimulatorPageState extends State<SimulatorPage>
    with SingleTickerProviderStateMixin {
  ArqSimulation sim = ArqSimulation(Protocol.stopWait);
  late final Ticker ticker;
  Duration? lastTick;
  bool playing = false;
  double speed = 1;
  bool delayMode = false;
  bool preserveOrder = true;
  final delayController = TextEditingController(text: '30');
  final settingsByProtocol = {
    for (final protocol in Protocol.values)
      protocol: ExperimentSettings.defaults(protocol),
  };
  final sequenceController = TextEditingController();
  final framesController = TextEditingController();
  final timeoutController = TextEditingController();
  final windowController = TextEditingController();
  final timelineController = ScrollController();
  String? settingsError;

  void loadSettings(ExperimentSettings settings) {
    sequenceController.text = '${settings.sequenceSpace - 1}';
    framesController.text = '${settings.totalFrames}';
    timeoutController.text = '${settings.timeout}';
    windowController.text = '${settings.window}';
    settingsError = null;
  }

  void applySettings() {
    final maxSequence = int.tryParse(sequenceController.text.trim());
    final frames = int.tryParse(framesController.text.trim());
    final timeout = double.tryParse(timeoutController.text.trim());
    final window = int.tryParse(windowController.text.trim());
    if (maxSequence == null ||
        frames == null ||
        timeout == null ||
        window == null) {
      setState(() => settingsError = '请输入有效的数字');
      return;
    }
    final settings = ExperimentSettings(
      sequenceSpace: maxSequence + 1,
      totalFrames: frames,
      timeout: timeout,
      window: window,
    );
    final error = settings.validate(sim.protocol);
    if (error != null) {
      setState(() => settingsError = error);
      return;
    }
    settingsByProtocol[sim.protocol] = settings;
    FocusScope.of(context).unfocus();
    reset();
  }

  @override
  void initState() {
    super.initState();
    loadSettings(settingsByProtocol[sim.protocol]!);
    ticker = createTicker((elapsed) {
      if (lastTick != null && playing) {
        final dt = (elapsed - lastTick!).inMicroseconds / 1000000;
        setState(() {
          sim.advanceTo(sim.time + dt * speed);
          if (sim.complete) {
            playing = false;
            ticker.stop();
          }
        });
      }
      lastTick = elapsed;
    });
  }

  @override
  void dispose() {
    ticker.dispose();
    sequenceController.dispose();
    framesController.dispose();
    timeoutController.dispose();
    windowController.dispose();
    delayController.dispose();
    timelineController.dispose();
    super.dispose();
  }

  void reset([Protocol? protocol]) {
    ticker.stop();
    setState(() {
      playing = false;
      final selected = protocol ?? sim.protocol;
      final settings = settingsByProtocol[selected]!;
      sim = ArqSimulation(selected, settings: settings)
        ..preserveOrder = preserveOrder;
      loadSettings(settings);
    });
  }

  void toggle() {
    setState(() {
      if (sim.complete) {
        sim = ArqSimulation(sim.protocol, settings: sim.settings)
          ..preserveOrder = preserveOrder;
      }
      sim.start();
      playing = !playing;
      lastTick = null;
      if (playing) {
        ticker.start();
      } else {
        ticker.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 800;
        return Scaffold(
          drawer: compact ? Drawer(child: SafeArea(child: _sidebar())) : null,
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (compact)
                  Builder(
                    builder: (context) => Container(
                      width: 60,
                      color: Colors.white,
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          IconButton(
                            onPressed: () => Scaffold.of(context).openDrawer(),
                            tooltip: '打开控制栏',
                            icon: const Icon(Icons.menu_rounded, color: blue),
                          ),
                          const SizedBox(height: 12),
                          IconButton(
                            onPressed: toggle,
                            tooltip: playing ? '暂停' : '开始或继续',
                            icon: Icon(
                              playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: blue,
                            ),
                          ),
                          IconButton(
                            onPressed: playing
                                ? null
                                : () => setState(() => sim.step()),
                            tooltip: '单步',
                            icon: const Icon(Icons.skip_next_rounded),
                          ),
                          IconButton(
                            onPressed: () => reset(),
                            tooltip: '重置',
                            icon: const Icon(Icons.restart_alt_rounded),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SizedBox(width: 270, child: _sidebar()),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _diagramCard(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sidebar() => Container(
    color: Colors.white,
    child: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: blue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.sync_alt_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'ARQ 协议',
                style: TextStyle(
                  color: ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          '协议',
          style: TextStyle(
            color: muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: canvasColor,
            borderRadius: BorderRadius.circular(9),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Protocol>(
              isExpanded: true,
              value: sim.protocol,
              items: Protocol.values
                  .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                  .toList(),
              onChanged: (p) {
                if (p != null) reset(p);
              },
              style: const TextStyle(
                color: ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: toggle,
          icon: Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 19,
          ),
          label: Text(
            playing
                ? '暂停'
                : sim.started && !sim.complete
                ? '继续'
                : '开始',
          ),
          style: FilledButton.styleFrom(backgroundColor: blue),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: playing ? null : () => setState(() => sim.step()),
                icon: const Icon(Icons.skip_next_rounded, size: 19),
                label: const Text('单步'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () => reset(),
              tooltip: '重置',
              icon: const Icon(Icons.restart_alt_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Text('速度', style: TextStyle(color: muted, fontSize: 12)),
            const Spacer(),
            Text(
              '${speed.toStringAsFixed(2)}×',
              style: const TextStyle(
                color: ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              child: Text('还原'),
              onPressed: () => setState(() => speed = 1.0),
            ),
          ],
        ),
        Slider(
          value: speed,
          min: 0.25,
          max: 5,
          onChanged: (v) => setState(() => speed = v),
        ),
        Text(
          '模拟时间  ${sim.time.toStringAsFixed(1)} s',
          style: const TextStyle(color: muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        const Divider(color: Color(0xffedf0f5)),
        const Text(
          '点击条带操作',
          style: TextStyle(
            color: ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('保持信道顺序', style: TextStyle(fontSize: 12)),
            subtitle: const Text(
              '关闭后延迟帧可能乱序到达',
              style: TextStyle(fontSize: 10),
            ),
            value: preserveOrder,
            onChanged: sim.started
                ? null
                : (value) => setState(() {
                    preserveOrder = value;
                    sim.preserveOrder = value;
                  }),
          ),
        ),
        DropdownButton<bool>(
          value: delayMode,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: false, child: Text('丢弃')),
            DropdownMenuItem(value: true, child: Text('延迟')),
          ],
          onChanged: (value) => setState(() => delayMode = value!),
        ),
        if (delayMode) ...[
          const SizedBox(height: 6),
          _settingField('额外延迟（秒）', delayController, decimal: true),
        ],
        const SizedBox(height: 20),
        const Divider(color: Color(0xffedf0f5)),
        const SizedBox(height: 12),
        const Text(
          '当前实验',
          style: TextStyle(
            color: ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          sim.protocol.label,
          style: const TextStyle(
            color: blue,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(switch (sim.protocol) {
          Protocol.stopWait => '一次发送一帧，超时后重传当前帧。',
          Protocol.goBackN => '累积确认。超时后重传所有已发送但未确认的帧。',
          Protocol.selectiveRepeat => '缓存乱序帧，累积确认；收到 NAK 或超时后重传对应帧。',
        }, style: const TextStyle(color: muted, fontSize: 12, height: 1.6)),
        const SizedBox(height: 14),
        _settingField(
          '序号上限（从 0 开始）',
          sequenceController,
          enabled: sim.protocol != Protocol.stopWait,
        ),
        const SizedBox(height: 10),
        _settingField('总帧数', framesController),
        const SizedBox(height: 10),
        _settingField('超时时间（秒）', timeoutController, decimal: true),
        const SizedBox(height: 10),
        _settingField(
          '窗口大小',
          windowController,
          enabled: sim.protocol != Protocol.stopWait,
        ),
        if (sim.protocol == Protocol.stopWait)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              '停止等待固定使用序号 0–1 和窗口大小 1',
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ),
        if (settingsError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              settingsError!,
              style: const TextStyle(color: Colors.red, fontSize: 11),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: applySettings,
                child: const Text('应用设置'),
              ),
            ),
            IconButton(
              onPressed: () {
                settingsByProtocol[sim.protocol] = ExperimentSettings.defaults(
                  sim.protocol,
                );
                FocusScope.of(context).unfocus();
                reset();
              },
              icon: Icon(Icons.restart_alt_rounded),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Divider(color: Color(0xffedf0f5)),
        const SizedBox(height: 12),
        const Text(
          '事件日志',
          style: TextStyle(
            color: ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        ...sim.log.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              entry,
              style: const TextStyle(
                color: Color(0xff637189),
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _settingField(
    String label,
    TextEditingController controller, {
    bool enabled = true,
    bool decimal = false,
  }) => TextField(
    controller: controller,
    enabled: enabled,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    style: const TextStyle(color: ink, fontSize: 13),
    decoration: InputDecoration(
      labelText: label,
      isDense: true,
      border: const OutlineInputBorder(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    ),
  );

  Widget _diagramCard() => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 17, 20, 12),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                '传输时序',
                style: TextStyle(
                  color: ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xffedf2ff),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  sim.protocol.label,
                  style: const TextStyle(
                    color: blue,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const _Legend(color: blue, label: '数据帧'),
              const SizedBox(width: 12),
              const _Legend(color: teal, label: '确认帧'),
              const SizedBox(width: 12),
              const _Legend(color: Color(0xffed8b56), label: '丢失'),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xffedf0f5)),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 13, 20, 5),
                    child: Row(
                      children: [
                        _participant('发送方', 'SENDER', blue),
                        const Spacer(),
                        if (constraints.maxWidth >= 420)
                          Text(
                            delayMode ? '点击传输中的条带以延迟' : '点击传输中的条带以丢帧',
                            style: TextStyle(color: muted, fontSize: 11),
                          ),
                        const Spacer(),
                        _participant('接收方', 'RECEIVER', teal, right: true),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, area) {
                        final painter = TimelinePainter(sim);
                        final size = Size(
                          area.maxWidth,
                          math.max(
                            area.maxHeight,
                            sim.time * TimelinePainter.scale + 50,
                          ),
                        );
                        if (timelineController.hasClients) {
                          final position = timelineController.position;
                          final oldMax = position.maxScrollExtent;
                          if (position.pixels >= oldMax - 1 &&
                              !position.isScrollingNotifier.value) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (timelineController.hasClients &&
                                  !position.isScrollingNotifier.value &&
                                  position.pixels >= oldMax - 1) {
                                timelineController.jumpTo(
                                  position.maxScrollExtent,
                                );
                              }
                            });
                          }
                        }
                        return Scrollbar(
                          controller: timelineController,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            key: const ValueKey('timeline'),
                            controller: timelineController,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (details) {
                                final frame = painter.hitTestFrame(
                                  details.localPosition,
                                  size,
                                );
                                if (frame != null) {
                                  if (delayMode) {
                                    final seconds = double.tryParse(
                                      delayController.text.trim(),
                                    );
                                    if (seconds == null ||
                                        !seconds.isFinite ||
                                        seconds <= 0 ||
                                        seconds > 3600) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                '延迟时间须大于 0 且不超过 3600 秒',
                                              ),
                                            ),
                                          );
                                    } else {
                                      setState(() => sim.delay(frame, seconds));
                                    }
                                  } else {
                                    setState(() => sim.drop(frame));
                                  }
                                }
                              },
                              child: CustomPaint(painter: painter, size: size),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight * 0.4,
                      ),
                      child: SingleChildScrollView(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _senderStatus()),
                            const SizedBox(width: 20),
                            Expanded(child: _receiverStatus()),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _participant(
    String title,
    String subtitle,
    Color color, {
    bool right = false,
  }) => Column(
    crossAxisAlignment: right
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(
        subtitle,
        style: const TextStyle(
          color: muted,
          fontSize: 9,
          letterSpacing: 1.3,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );

  Widget _senderStatus() {
    return _statusBox('发送方 · 窗口 ${sim.sender.protocol.window}', [
      if (sim.protocol != Protocol.selectiveRepeat)
        '基序号  ${sim.sender.base % sim.sender.protocol.sequenceSpace} | 下一个  ${sim.sender.next % sim.sender.protocol.sequenceSpace}'
      else ...[
        '基序号  ${sim.sender.base % sim.sender.protocol.sequenceSpace}',
        '下一个  ${sim.sender.next % sim.sender.protocol.sequenceSpace}',
      ],
    ], blue);
  }

  Widget _receiverStatus() => _statusBox(
    '接收方 ${sim.protocol != Protocol.selectiveRepeat ? '· 窗口 1' : ''}',
    [
      '期待序号  ${sim.receiver.expected % sim.sender.protocol.sequenceSpace} | 已交付 ${sim.receiver.delivered.length} / ${sim.settings.totalFrames} | ${sim.deliveryError ? '交付异常' : ''}',
      if (sim.protocol == Protocol.selectiveRepeat)
        '缓存  ${sim.receiver.buffer.isEmpty ? '—' : (sim.receiver.buffer.keys.toList()..sort()).join('、')}',
    ],
    teal,
  );

  Widget _statusBox(String title, List<String> lines, Color color) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        ...lines.map(
          (line) => Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(line, style: const TextStyle(color: ink, fontSize: 11)),
          ),
        ),
      ],
    ),
  );

  Widget _card({required Widget child, EdgeInsetsGeometry? padding}) =>
      Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xffe8ecf3)),
        ),
        child: child,
      );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: muted, fontSize: 10)),
    ],
  );
}

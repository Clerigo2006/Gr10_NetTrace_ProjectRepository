import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/sandbox/ios_cli_engine.dart';
import 'package:nettrace_development/sandbox/network_engine.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/input_field.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

Future<void> showDeviceInspectorModal({
  required BuildContext context,
  required SandboxTopology topology,
  required NetworkDevice device,
  void Function(String sourceDeviceId, String targetIp)? onSuccessfulPing,
  List<String> suggestedCommands = const [],
}) {
  return showGameDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    builder: (_) => _DeviceInspectorDialog(
      topology: topology,
      device: device,
      onSuccessfulPing: onSuccessfulPing,
      suggestedCommands: suggestedCommands,
    ),
  );
}

class _DeviceInspectorDialog extends StatefulWidget {
  const _DeviceInspectorDialog({
    required this.topology,
    required this.device,
    this.onSuccessfulPing,
    this.suggestedCommands = const [],
  });

  final SandboxTopology topology;
  final NetworkDevice device;
  final void Function(String sourceDeviceId, String targetIp)? onSuccessfulPing;
  final List<String> suggestedCommands;

  @override
  State<_DeviceInspectorDialog> createState() => _DeviceInspectorDialogState();
}

class _DeviceInspectorDialogState extends State<_DeviceInspectorDialog> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.device.lastInspectorTab.clamp(0, _tabs.length - 1);
  }

  List<String> get _tabs {
    switch (widget.device.type) {
      case DeviceType.hub:
      case DeviceType.repeater:
        return const ['PHYSICAL & PORTS'];
      case DeviceType.printer:
        return const ['IP CONFIG', 'PRINTER', 'PHYSICAL'];
      case DeviceType.router1941:
      case DeviceType.router2911:
      case DeviceType.switch2960:
        return const ['PHYSICAL & PORTS', 'IOS CLI'];
      case DeviceType.pc:
      case DeviceType.laptop:
        return const ['IP CONFIG', 'COMMAND PROMPT', 'CONSOLE', 'PHYSICAL'];
      case DeviceType.server:
        return const ['IP CONFIG', 'SERVICES (DHCP/DNS)', 'CMD PROMPT', 'PHYSICAL'];
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final double availH =
        math.max(110.0, mq.size.height - mq.viewInsets.bottom - 14.0);
    final double maxH = availH.clamp(110.0, 480.0);
    final bool compactKeyboard = mq.viewInsets.bottom > 60.0 && maxH < 250.0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 700,
          maxHeight: maxH,
        ),
        child: ListenableBuilder(
          listenable: widget.topology,
          builder: (context, _) {
            final dev = widget.device;
            return CustomPaint(
              painter: const PixelChamferPainter(
                fillColor: Color(0xF00B1220),
                borderColor: Color(0xFF3B4D6B),
                notchSize: 5,
                borderWidth: 1.5,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  14,
                  compactKeyboard ? 6 : 10,
                  14,
                  compactKeyboard ? 6 : 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Bar
                    Row(
                      children: [
                        Image.asset(
                          dev.type.assetPath,
                          width: compactKeyboard ? 24 : 34,
                          height: compactKeyboard ? 18 : 26,
                          filterQuality: FilterQuality.none,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${dev.hostname} (${dev.type.modelLabel})',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: const Color(0xFFF3A833),
                              fontSize: compactKeyboard ? 11 : 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        // Power Indicator Pill
                        GamePressable(
                          onTap: () {
                            dev.poweredOn = !dev.poweredOn;
                            widget.topology.notifyConfigChanged();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF17243B),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: dev.poweredOn
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFFEF4444),
                                width: 1.3,
                              ),
                            ),
                            child: Text(
                              dev.poweredOn ? 'PWR: ON' : 'PWR: OFF',
                              style: TextStyle(
                                fontFamily: 'Silkscreen',
                                color: dev.poweredOn
                                    ? const Color(0xFF22C55E)
                                    : const Color(0xFFEF4444),
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GamePressable(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF17243B),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF3B4D6B),
                                width: 1.3,
                              ),
                            ),
                            child: const Text(
                              'X',
                              style: TextStyle(
                                fontFamily: 'Silkscreen',
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: compactKeyboard ? 4 : 8),

                    // Tab Strip
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(_tabs.length, (i) {
                          final active = _tabIndex == i;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: GamePressable(
                              onTap: () => setState(() {
                                _tabIndex = i;
                                widget.device.lastInspectorTab = i;
                              }),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: compactKeyboard ? 3 : 6,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? const Color(0xFF17243B)
                                      : const Color(0xFF0F182B),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: active
                                        ? const Color(0xFFFBBF24)
                                        : const Color(0xFF3B4D6B),
                                    width: 1.3,
                                  ),
                                ),
                                child: Text(
                                  _tabs[i],
                                  style: TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: active
                                        ? Colors.white
                                        : const Color(0xFF94A3B8),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    SizedBox(height: compactKeyboard ? 5 : 10),

                    // Active Tab Body
                    Expanded(
                      child: GameContentTransition(
                        selection: _tabIndex,
                        child: _buildActiveTab(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildActiveTab() {
    final dev = widget.device;
    if (dev.type.isRepeatingDevice || (dev.type == DeviceType.printer && _tabIndex == 2)) {
      return _PhysicalAndPortsTab(topology: widget.topology, device: dev);
    }
    if (dev.type == DeviceType.printer && _tabIndex == 1) {
      return Center(child: Text('Test pages printed: ${dev.pagesPrinted}\n'
          'On a PC, open Command Prompt and enter print followed by the printer IP address.',
          textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)));
    }
    if (dev.type.hasIosCli) {
      if (_tabIndex == 0) {
        return _PhysicalAndPortsTab(topology: widget.topology, device: dev);
      }
      return _IosTerminalTab(
        topology: widget.topology,
        targetDevice: dev,
        suggestedCommands: widget.suggestedCommands,
      );
    }

    if (dev.type == DeviceType.server) {
      switch (_tabIndex) {
        case 0:
          return _EndDeviceIpConfigTab(topology: widget.topology, device: dev);
        case 1:
          return _ServerServicesTab(topology: widget.topology, server: dev);
        case 2:
          return _HostCommandPromptTab(
            topology: widget.topology,
            host: dev,
            onSuccessfulPing: widget.onSuccessfulPing,
            suggestedCommands: widget.suggestedCommands,
          );
        default:
          return _PhysicalAndPortsTab(topology: widget.topology, device: dev);
      }
    }

    // PC / Laptop
    switch (_tabIndex) {
      case 0:
        return _EndDeviceIpConfigTab(topology: widget.topology, device: dev);
      case 1:
        return _HostCommandPromptTab(
          topology: widget.topology,
          host: dev,
          onSuccessfulPing: widget.onSuccessfulPing,
          suggestedCommands: widget.suggestedCommands,
        );
      case 2:
        final consolePeer = widget.topology.getConsoleTarget(dev.id);
        if (consolePeer == null) {
          return Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F182B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF3B4D6B), width: 1.3),
              ),
              child: const Text(
                'NO CONSOLE SESSION\n\nAttach a cyan Console cable between this device\'s RS232 port and a Router or Switch Console0 port.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: Color(0xFFCBD5E1),
                  fontSize: 10,
                  height: 1.5,
                ),
              ),
            ),
          );
        }
        return _IosTerminalTab(
          topology: widget.topology,
          targetDevice: consolePeer,
          bannerNote: 'RS232 CONSOLE CONNECTED TO ${consolePeer.hostname} (9600 8N1)',
          suggestedCommands: widget.suggestedCommands,
        );
      default:
        return _PhysicalAndPortsTab(topology: widget.topology, device: dev);
    }
  }
}

// ---------------------------------------------------------------------------
// TAB A: Physical Chassis + Quick Port Status / Hostname Config
// ---------------------------------------------------------------------------
class _PhysicalAndPortsTab extends StatefulWidget {
  const _PhysicalAndPortsTab({
    required this.topology,
    required this.device,
  });

  final SandboxTopology topology;
  final NetworkDevice device;

  @override
  State<_PhysicalAndPortsTab> createState() => _PhysicalAndPortsTabState();
}

class _PhysicalAndPortsTabState extends State<_PhysicalAndPortsTab> {
  late final TextEditingController _hostnameController;

  @override
  void initState() {
    super.initState();
    _hostnameController = TextEditingController(
      text: widget.device.draftHostname ?? widget.device.hostname,
    )..addListener(() {
        widget.device.draftHostname = _hostnameController.text;
      });
  }

  @override
  void dispose() {
    _hostnameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dev = widget.device;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hardware Chassis Bay + Hostname Row
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F182B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF233047), width: 1.3),
            ),
            child: Row(
              children: [
                Image.asset(
                  dev.type.assetPath,
                  width: 96,
                  height: 72,
                  filterQuality: FilterQuality.none,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DISPLAY / HOSTNAME',
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFF94A3B8),
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: NetTraceInputField(
                              controller: _hostnameController,
                              hintText: 'Hostname',
                              height: 36,
                            ),
                          ),
                          const SizedBox(width: 8),
                          CyberButton(
                            label: 'APPLY',
                            width: 96,
                            height: 36,
                            variant: PixelButtonVariant.primary,
                            showChevron: false,
                            onTap: () {
                              final next = _hostnameController.text.trim();
                              if (next.isNotEmpty) {
                                dev.hostname = next;
                                dev.draftHostname = null;
                                widget.topology.notifyConfigChanged();
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          const Text(
            'INTERFACES & PORTS',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF38E8FF),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),

          ...dev.ports.map((port) {
            final plugged = port.connectedLinkId != null;
            return Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF17243B),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 145,
                    child: Text(
                      port.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      port.isConsole
                          ? 'RS-232 Serial'
                          : dev.type.isRepeatingDevice ? 'Ethernet' : (dev.type == DeviceType.switch2960
                              ? (port.mode == PortMode.trunk
                                  ? '802.1Q Trunk'
                                  : 'Access VLAN ${port.accessVlan}')
                              : (port.hasIp
                                  ? '${port.ipAddress}/${Ipv4Utils.prefixLength(port.subnetMask)}'
                                  : 'No IPv4')),
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 11,
                      ),
                    ),
                  ),
                  Text(
                    plugged ? 'CABLED' : 'UNPLUGGED',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: plugged
                          ? const Color(0xFF38E8FF)
                          : const Color(0xFF64748B),
                      fontSize: 9,
                    ),
                  ),
                  if (!port.isConsole) ...[
                    const SizedBox(width: 10),
                    GamePressable(
                      onTap: () {
                        port.adminUp = !port.adminUp;
                        widget.topology.notifyConfigChanged();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1422),
                          border: Border.all(
                            color: port.adminUp
                                ? const Color(0xFF22C55E)
                                : const Color(0xFFEF4444),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          port.adminUp ? 'UP' : 'SHUT',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: port.adminUp
                                ? const Color(0xFF22C55E)
                                : const Color(0xFFEF4444),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TAB B: Cisco IOS CLI Terminal with Mobile Quick-Key Bar
// ---------------------------------------------------------------------------
class _IosTerminalTab extends StatefulWidget {
  const _IosTerminalTab({
    required this.topology,
    required this.targetDevice,
    this.bannerNote,
    this.suggestedCommands = const [],
  });

  final SandboxTopology topology;
  final NetworkDevice targetDevice;
  final String? bannerNote;
  final List<String> suggestedCommands;

  @override
  State<_IosTerminalTab> createState() => _IosTerminalTabState();
}

class _IosTerminalTabState extends State<_IosTerminalTab> {
  late final TextEditingController _cmdController;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _inputFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _cmdController = TextEditingController(
      text: widget.targetDevice.draftIosCommand,
    )..addListener(() {
        widget.targetDevice.draftIosCommand = _cmdController.text;
      });
  }

  static const List<String> _routerQuickTokens = [
    '?',
    'en',
    'conf t',
    'int g0/0',
    'ip address ',
    'no shut',
    'ip route ',
    'ip dhcp pool ',
    'sh ip int br',
    'sh ip route',
    'sh run',
    'end',
  ];

  static const List<String> _switchQuickTokens = [
    '?',
    'en',
    'conf t',
    'vlan ',
    'int f0/1',
    'switchport mode access',
    'switchport access vlan ',
    'switchport mode trunk',
    'sh vlan br',
    'sh mac address-table',
    'sh run',
    'end',
  ];

  @override
  void dispose() {
    _cmdController.dispose();
    _scrollController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void _submitCommand([String? overrideLine]) {
    final text = overrideLine ?? _cmdController.text;
    IosCliEngine.executeIos(
      widget.topology, widget.targetDevice, text,
      onPingResult: GameSfx.playPacketResult,
    );
    if (overrideLine == null) {
      _cmdController.clear();
      widget.targetDevice.draftIosCommand = '';
    }
    _scrollToBottom();
    _inputFocus.requestFocus();
  }

  void _handleChipTap(String token) {
    if (token.endsWith(' ')) {
      _cmdController.text = '${_cmdController.text}$token';
      _cmdController.selection = TextSelection.fromPosition(
        TextPosition(offset: _cmdController.text.length),
      );
      _inputFocus.requestFocus();
    } else {
      _submitCommand(token);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dev = widget.targetDevice;
    final quickList = dev.type.isRouter
        ? _routerQuickTokens
        : _switchQuickTokens;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double availH = constraints.maxHeight;
        final bool showChips = availH >= 132;
        final bool showBanner = widget.bannerNote != null && availH >= 152;
        final bool showLog = availH >= 64;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showBanner)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                color: const Color(0xFF1B7A9E),
                child: Text(
                  widget.bannerNote!,
                  style: const TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Colors.white,
                    fontSize: 9,
                  ),
                ),
              ),

            // Terminal Scroll View (shrinks dynamically under soft keyboard)
            if (showLog)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF070B14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF233047), width: 1.3),
                  ),
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: dev.iosLog.length,
                    itemBuilder: (context, index) {
                      return SelectableText(
                        dev.iosLog[index],
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          color: Color(0xFF4ADE80),
                          fontSize: 12,
                          height: 1.35,
                        ),
                      );
                    },
                  ),
                ),
              )
            else
              const Spacer(),
            const SizedBox(height: 5),

            // Mobile Quick-Key Shortcut Strip
            if (showChips) ...[
              SizedBox(
                height: 28,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _QuickChip(
                      label: 'TAB',
                      highlight: true,
                      onTap: () {
                        _cmdController.text = IosCliEngine.tabComplete(
                          dev,
                          _cmdController.text,
                        );
                        _cmdController.selection = TextSelection.fromPosition(
                          TextPosition(offset: _cmdController.text.length),
                        );
                        _inputFocus.requestFocus();
                      },
                    ),
                    ...widget.suggestedCommands.map(
                      (cmd) => _QuickChip(
                        label: cmd.trim(),
                        highlight: true,
                        onTap: () => _handleChipTap(cmd.trim()),
                      ),
                    ),
                    ...quickList.map(
                      (t) => _QuickChip(
                        label: t.trim(),
                        onTap: () => _handleChipTap(t),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
            ],

            // Command Input Row (always pinned visible above mobile keyboard)
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF070B14),
                border: Border.all(color: const Color(0xFFF3A833), width: 1.5),
              ),
              child: Row(
                children: [
                  Text(
                    '${IosCliEngine.promptFor(dev)} ',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      color: Color(0xFFF3A833),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _cmdController,
                      focusNode: _inputFocus,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submitCommand(),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: Colors.white,
                        fontSize: 12,
                      ),
                      decoration: const InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: 'Enter IOS command...',
                        hintStyle: TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  GamePressable(
                    onTap: _submitCommand,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Text(
                        'RUN',
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFF38E8FF),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// TAB C: End-Device Desktop IP Configuration (DHCP / Static)
// ---------------------------------------------------------------------------
class _EndDeviceIpConfigTab extends StatefulWidget {
  const _EndDeviceIpConfigTab({
    required this.topology,
    required this.device,
  });

  final SandboxTopology topology;
  final NetworkDevice device;

  @override
  State<_EndDeviceIpConfigTab> createState() => _EndDeviceIpConfigTabState();
}

class _EndDeviceIpConfigTabState extends State<_EndDeviceIpConfigTab> {
  late final TextEditingController _ipCtrl;
  late final TextEditingController _maskCtrl;
  late final TextEditingController _gwCtrl;
  late final TextEditingController _dnsCtrl;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  void _syncControllers({bool init = true}) {
    final dev = widget.device;
    final nic = dev.primaryNic;
    if (init) {
      _ipCtrl = TextEditingController(
        text: dev.draftStaticIp ?? (nic?.ipAddress ?? ''),
      )..addListener(() => widget.device.draftStaticIp = _ipCtrl.text);
      _maskCtrl = TextEditingController(
        text: dev.draftStaticMask ??
            ((nic?.subnetMask.isNotEmpty ?? false)
                ? nic!.subnetMask
                : '255.255.255.0'),
      )..addListener(() => widget.device.draftStaticMask = _maskCtrl.text);
      _gwCtrl = TextEditingController(
        text: dev.draftStaticGw ?? dev.defaultGateway,
      )..addListener(() => widget.device.draftStaticGw = _gwCtrl.text);
      _dnsCtrl = TextEditingController(
        text: dev.draftStaticDns ?? dev.dnsServer,
      )..addListener(() => widget.device.draftStaticDns = _dnsCtrl.text);
    } else {
      dev.draftStaticIp = null;
      dev.draftStaticMask = null;
      dev.draftStaticGw = null;
      dev.draftStaticDns = null;
      _ipCtrl.text = nic?.ipAddress ?? '';
      _maskCtrl.text = nic?.subnetMask ?? '';
      _gwCtrl.text = dev.defaultGateway;
      _dnsCtrl.text = dev.dnsServer;
    }
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    _maskCtrl.dispose();
    _gwCtrl.dispose();
    _dnsCtrl.dispose();
    super.dispose();
  }

  void _applyStatic() {
    final ip = _ipCtrl.text.trim();
    final mask = _maskCtrl.text.trim();
    final gw = _gwCtrl.text.trim();
    final dns = _dnsCtrl.text.trim();

    if (!Ipv4Utils.isValidIp(ip) || !Ipv4Utils.isValidMask(mask)) {
      setState(() => _statusMsg = 'Enter a valid IPv4 address and subnet mask.');
      return;
    }
    if (gw.isNotEmpty && !Ipv4Utils.isValidIp(gw)) {
      setState(() => _statusMsg = 'Invalid Default Gateway IP.');
      return;
    }
    if (dns.isNotEmpty && !Ipv4Utils.isValidIp(dns)) {
      setState(() => _statusMsg = 'Invalid DNS Server IP.');
      return;
    }

    final dev = widget.device;
    dev.useDhcp = false;
    dev.primaryNic
      ?..ipAddress = ip
      ..subnetMask = mask;
    dev.defaultGateway = gw;
    dev.dnsServer = dns;
    dev.draftStaticIp = null;
    dev.draftStaticMask = null;
    dev.draftStaticGw = null;
    dev.draftStaticDns = null;
    widget.topology.notifyConfigChanged();
    setState(() => _statusMsg = 'Static IPv4 configuration applied.');
  }

  void _enableDhcp() {
    final msg = widget.topology.requestDhcp(widget.device.id);
    _syncControllers(init: false);
    setState(() => _statusMsg = msg);
  }

  @override
  Widget build(BuildContext context) {
    final dev = widget.device;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: CyberButton(
                  label: 'DHCP',
                  height: 36,
                  variant: dev.useDhcp
                      ? PixelButtonVariant.primary
                      : PixelButtonVariant.secondary,
                  showChevron: false,
                  onTap: _enableDhcp,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CyberButton(
                  label: 'STATIC',
                  height: 36,
                  variant: !dev.useDhcp
                      ? PixelButtonVariant.primary
                      : PixelButtonVariant.secondary,
                  showChevron: false,
                  onTap: () {
                    dev.useDhcp = false;
                    widget.topology.notifyConfigChanged();
                    setState(() => _statusMsg = null);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'IPV4 ADDRESS',
                  controller: _ipCtrl,
                  hint: '192.168.10.10',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LabeledField(
                  label: 'SUBNET MASK',
                  controller: _maskCtrl,
                  hint: '255.255.255.0',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'DEFAULT GATEWAY',
                  controller: _gwCtrl,
                  hint: '192.168.10.1',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LabeledField(
                  label: 'DNS SERVER',
                  controller: _dnsCtrl,
                  hint: '192.168.10.2',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _statusMsg ?? 'MAC: ${dev.primaryNic?.macAddress ?? ''}',
                  style: const TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Color(0xFF38E8FF),
                    fontSize: 9,
                  ),
                ),
              ),
              if (!dev.useDhcp)
                CyberButton(
                  label: 'SAVE STATIC IP',
                  width: 175,
                  height: 36,
                  variant: PixelButtonVariant.primary,
                  showChevron: false,
                  onTap: _applyStatic,
                )
              else
                CyberButton(
                  label: 'RENEW DHCP',
                  width: 155,
                  height: 36,
                  variant: PixelButtonVariant.primary,
                  showChevron: false,
                  onTap: _enableDhcp,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TAB D: PC / Server Command Prompt (`C:\>`)
// ---------------------------------------------------------------------------
class _HostCommandPromptTab extends StatefulWidget {
  const _HostCommandPromptTab({
    required this.topology,
    required this.host,
    this.onSuccessfulPing,
    this.suggestedCommands = const [],
  });

  final SandboxTopology topology;
  final NetworkDevice host;
  final void Function(String sourceDeviceId, String targetIp)? onSuccessfulPing;
  final List<String> suggestedCommands;

  @override
  State<_HostCommandPromptTab> createState() => _HostCommandPromptTabState();
}

class _HostCommandPromptTabState extends State<_HostCommandPromptTab> {
  late final TextEditingController _cmdCtrl;
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();

  static const List<String> _hostChips = [
    'ipconfig /all',
    'ipconfig /renew',
    'ping ',
    'nslookup ',
    'print ',
    'tracert ',
    'arp -a',
    'cls',
  ];

  @override
  void initState() {
    super.initState();
    _cmdCtrl = TextEditingController(text: widget.host.draftHostCommand)
      ..addListener(() {
        widget.host.draftHostCommand = _cmdCtrl.text;
      });
  }

  @override
  void dispose() {
    _cmdCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _run([String? override]) {
    final text = override ?? _cmdCtrl.text;
    IosCliEngine.executeHostPrompt(
      widget.topology,
      widget.host,
      text,
      onPingResult: GameSfx.playPacketResult,
      onSuccessfulPing: (targetIp) {
        widget.onSuccessfulPing?.call(widget.host.id, targetIp);
      },
    );
    if (override == null) {
      _cmdCtrl.clear();
      widget.host.draftHostCommand = '';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.host.consoleOutput;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double availH = constraints.maxHeight;
        final bool showChips = availH >= 122;
        final bool showLog = availH >= 64;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showLog)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF070B14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF233047), width: 1.3),
                  ),
                  child: lines.isEmpty
                      ? const Text(
                          'NetTrace OS [Version 1.0]\nType "help", "ipconfig", "ping <ip/domain>", or "nslookup <domain>".',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            color: Color(0xFFE2E8F0),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          itemCount: lines.length,
                          itemBuilder: (context, i) => SelectableText(
                            lines[i],
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              color: Color(0xFFE2E8F0),
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ),
                ),
              )
            else
              const Spacer(),
            const SizedBox(height: 5),
            if (showChips) ...[
              SizedBox(
                height: 28,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ...widget.suggestedCommands.map((cmd) {
                      return _QuickChip(
                        label: cmd.trim(),
                        highlight: true,
                        onTap: () => _run(cmd.trim()),
                      );
                    }),
                    ..._hostChips.map((chip) {
                      return _QuickChip(
                        label: chip.trim(),
                        onTap: () {
                          if (chip.endsWith(' ')) {
                            _cmdCtrl.text = chip;
                            _cmdCtrl.selection = TextSelection.fromPosition(
                              TextPosition(offset: _cmdCtrl.text.length),
                            );
                            _focusNode.requestFocus();
                          } else {
                            _run(chip);
                          }
                        },
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 5),
            ],
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF070B14),
                border: Border.all(color: const Color(0xFF38E8FF), width: 1.5),
              ),
              child: Row(
                children: [
                  const Text(
                    'C:\\> ',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      color: Color(0xFF38E8FF),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _cmdCtrl,
                      focusNode: _focusNode,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _run(),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        color: Colors.white,
                        fontSize: 12,
                      ),
                      decoration: const InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: 'ping nettrace.lab',
                        hintStyle: TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  GamePressable(
                    onTap: _run,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Text(
                        'RUN',
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFFF3A833),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// TAB E: Server-PT Services (DHCP Pool + DNS Records)
// ---------------------------------------------------------------------------
class _ServerServicesTab extends StatefulWidget {
  const _ServerServicesTab({
    required this.topology,
    required this.server,
  });

  final SandboxTopology topology;
  final NetworkDevice server;

  @override
  State<_ServerServicesTab> createState() => _ServerServicesTabState();
}

class _ServerServicesTabState extends State<_ServerServicesTab> {
  int _serviceSubTab = 0; // 0 = DHCP, 1 = DNS

  late final TextEditingController _netCtrl;
  late final TextEditingController _maskCtrl;
  late final TextEditingController _gwCtrl;
  late final TextEditingController _dnsCtrl;
  late final TextEditingController _startCtrl;

  late final TextEditingController _domainCtrl;
  late final TextEditingController _recordIpCtrl;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    final p = widget.server.serverDhcpPool;
    _netCtrl = TextEditingController(text: p.network);
    _maskCtrl = TextEditingController(text: p.mask);
    _gwCtrl = TextEditingController(text: p.defaultGateway);
    _dnsCtrl = TextEditingController(text: p.dnsServer);
    _startCtrl = TextEditingController(text: p.startIp);
    _domainCtrl = TextEditingController(text: widget.server.draftDnsDomain)
      ..addListener(() {
        widget.server.draftDnsDomain = _domainCtrl.text;
      });
    _recordIpCtrl = TextEditingController(text: widget.server.draftDnsRecordIp)
      ..addListener(() {
        widget.server.draftDnsRecordIp = _recordIpCtrl.text;
      });
  }

  @override
  void dispose() {
    _netCtrl.dispose();
    _maskCtrl.dispose();
    _gwCtrl.dispose();
    _dnsCtrl.dispose();
    _startCtrl.dispose();
    _domainCtrl.dispose();
    _recordIpCtrl.dispose();
    super.dispose();
  }

  void _saveDhcpPool() {
    if (!Ipv4Utils.isValidIp(_netCtrl.text.trim()) ||
        !Ipv4Utils.isValidMask(_maskCtrl.text.trim())) {
      setState(() => _feedback = 'Invalid pool network or mask.');
      return;
    }
    widget.server.serverDhcpPool
      ..network = _netCtrl.text.trim()
      ..mask = _maskCtrl.text.trim()
      ..defaultGateway = _gwCtrl.text.trim()
      ..dnsServer = _dnsCtrl.text.trim()
      ..startIp = _startCtrl.text.trim();
    widget.topology.notifyConfigChanged();
    setState(() => _feedback = 'DHCP pool settings saved.');
  }

  void _addDnsRecord() {
    final dom = _domainCtrl.text.trim();
    final ip = _recordIpCtrl.text.trim();
    if (dom.isEmpty || !Ipv4Utils.isValidIp(ip)) {
      setState(() => _feedback = 'Enter a domain name and valid IPv4 address.');
      return;
    }
    widget.server.dnsRecords
        .removeWhere((r) => r.domain.toLowerCase() == dom.toLowerCase());
    widget.server.dnsRecords.add(DnsRecord(domain: dom, ipAddress: ip));
    _domainCtrl.clear();
    _recordIpCtrl.clear();
    widget.server.draftDnsDomain = '';
    widget.server.draftDnsRecordIp = '';
    widget.topology.notifyConfigChanged();
    setState(() => _feedback = 'Added A-record $dom -> $ip');
  }

  @override
  Widget build(BuildContext context) {
    final srv = widget.server;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: CyberButton(
                label: 'DHCP SERVICE (${srv.dhcpServiceEnabled ? 'ON' : 'OFF'})',
                height: 34,
                variant: _serviceSubTab == 0
                    ? PixelButtonVariant.primary
                    : PixelButtonVariant.secondary,
                showChevron: false,
                onTap: () => setState(() {
                  _serviceSubTab = 0;
                  _feedback = null;
                }),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CyberButton(
                label: 'DNS SERVICE (${srv.dnsServiceEnabled ? 'ON' : 'OFF'})',
                height: 34,
                variant: _serviceSubTab == 1
                    ? PixelButtonVariant.primary
                    : PixelButtonVariant.secondary,
                showChevron: false,
                onTap: () => setState(() {
                  _serviceSubTab = 1;
                  _feedback = null;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            child: _serviceSubTab == 0
                ? _buildDhcpBody(srv)
                : _buildDnsBody(srv),
          ),
        ),
      ],
    );
  }

  Widget _buildDhcpBody(NetworkDevice srv) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'SERVER DHCP DAEMON',
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            CyberButton(
              label: srv.dhcpServiceEnabled ? 'SERVICE: ON' : 'SERVICE: OFF',
              width: 145,
              height: 32,
              variant: srv.dhcpServiceEnabled
                  ? PixelButtonVariant.primary
                  : PixelButtonVariant.secondary,
              showChevron: false,
              onTap: () {
                srv.dhcpServiceEnabled = !srv.dhcpServiceEnabled;
                widget.topology.notifyConfigChanged();
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _LabeledField(
                label: 'POOL NETWORK',
                controller: _netCtrl,
                hint: '192.168.10.0',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _LabeledField(
                label: 'SUBNET MASK',
                controller: _maskCtrl,
                hint: '255.255.255.0',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _LabeledField(
                label: 'START IP',
                controller: _startCtrl,
                hint: '192.168.10.50',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _LabeledField(
                label: 'DEFAULT GATEWAY',
                controller: _gwCtrl,
                hint: '192.168.10.1',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _LabeledField(
                label: 'DNS SERVER',
                controller: _dnsCtrl,
                hint: '192.168.10.2',
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: CyberButton(
                label: 'SAVE POOL',
                width: 135,
                height: 36,
                variant: PixelButtonVariant.primary,
                showChevron: false,
                onTap: _saveDhcpPool,
              ),
            ),
          ],
        ),
        if (_feedback != null) ...[
          const SizedBox(height: 6),
          Text(
            _feedback!,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF38E8FF),
              fontSize: 9,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'ACTIVE LEASES (${srv.serverDhcpPool.leases.length})',
          style: const TextStyle(
            fontFamily: 'Silkscreen',
            color: Color(0xFF94A3B8),
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 4),
        ...srv.serverDhcpPool.leases.entries.map(
          (e) => Container(
            margin: const EdgeInsets.only(bottom: 3),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF17243B),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${e.value}  <-  MAC ${e.key}',
              style: const TextStyle(
                fontFamily: 'monospace',
                color: Colors.white,
                fontSize: 11,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDnsBody(NetworkDevice srv) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'AUTHORITATIVE DNS RECORDS',
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            CyberButton(
              label: srv.dnsServiceEnabled ? 'SERVICE: ON' : 'SERVICE: OFF',
              width: 145,
              height: 32,
              variant: srv.dnsServiceEnabled
                  ? PixelButtonVariant.primary
                  : PixelButtonVariant.secondary,
              showChevron: false,
              onTap: () {
                srv.dnsServiceEnabled = !srv.dnsServiceEnabled;
                widget.topology.notifyConfigChanged();
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 5,
              child: _LabeledField(
                label: 'DOMAIN NAME',
                controller: _domainCtrl,
                hint: 'intranet.lab',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: _LabeledField(
                label: 'A-RECORD IPV4',
                controller: _recordIpCtrl,
                hint: '192.168.10.2',
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: CyberButton(
                label: 'ADD',
                width: 90,
                height: 36,
                variant: PixelButtonVariant.primary,
                showChevron: false,
                onTap: _addDnsRecord,
              ),
            ),
          ],
        ),
        if (_feedback != null) ...[
          const SizedBox(height: 6),
          Text(
            _feedback!,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF38E8FF),
              fontSize: 9,
            ),
          ),
        ],
        const SizedBox(height: 8),
        ...srv.dnsRecords.map(
          (rec) => Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            color: const Color(0xFF141C2E),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    rec.domain,
                    style: const TextStyle(
                      color: Color(0xFFF3A833),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: Text(
                    rec.ipAddress,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ),
                GamePressable(
                  onTap: () {
                    srv.dnsRecords.remove(rec);
                    widget.topology.notifyConfigChanged();
                  },
                  child: const Text(
                    'DEL',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Color(0xFFF87171),
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    required this.hint,
  });

  final String label;
  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Silkscreen',
            color: Color(0xFF94A3B8),
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 4),
        NetTraceInputField(
          controller: controller,
          hintText: hint,
          height: 36,
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.onTap,
    this.highlight = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GamePressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: highlight
                ? const Color(0xFF1E293B)
                : const Color(0xFF141C2E),
            border: Border.all(
              color: highlight
                  ? const Color(0xFFF3A833)
                  : const Color(0xFF546082),
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'monospace',
              color: highlight ? const Color(0xFFF3A833) : Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

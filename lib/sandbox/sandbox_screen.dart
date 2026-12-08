import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:nettrace_development/services/sandbox_presets_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:nettrace_development/sandbox/cisco_canvas_painter.dart';
import 'package:nettrace_development/sandbox/device_inspector_modal.dart';
import 'package:nettrace_development/sandbox/network_engine.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

enum SandboxToolMode {
  select,
  connect,
  pdu,
  delete,
}

enum DrawerCategory {
  network,
  endDevices,
  cables,
}

class SandboxScreen extends StatefulWidget {
  const SandboxScreen({super.key, this.topology});

  final SandboxTopology? topology;

  @override
  State<SandboxScreen> createState() => _SandboxScreenState();
}

class _SandboxScreenState extends State<SandboxScreen>
    with SingleTickerProviderStateMixin {
  late final SandboxTopology _topology;
  late final bool _ownsTopology;
  final TransformationController _viewController = TransformationController();

  SandboxToolMode _toolMode = SandboxToolMode.select;
  DrawerCategory _drawerCategory = DrawerCategory.network;
  CableType _selectedCable = CableType.auto;
  bool _showDrawer = true;

  // Pending 2-step interaction state (for Connect or Simple PDU)
  String? _pendingSourceDeviceId;
  String? _pendingSourcePortName;
  String _statusBanner =
      'Tap a device to configure CLI/IP, drag to move, or test with PDU.';

  // PDU animation controller
  late final AnimationController _pduAnimController;
  String? _lastAnimatedPduId;
  int _spawnStagger = 0;

  @override
  void initState() {
    super.initState();
    if (widget.topology != null) {
      _topology = widget.topology!;
      _ownsTopology = false;
    } else {
      _topology = SandboxTopology();
      final savedTopology = NetTraceAppState.instance.sandboxTopologyJson;
      if (savedTopology != null) {
        _topology.loadFromJson(savedTopology);
      }
      _ownsTopology = true;
    }

    _pduAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          Future<void>.delayed(const Duration(milliseconds: 350), () {
            if (mounted) {
              _topology.clearActivePdu();
            }
          });
        }
      });

    _topology.addListener(_onTopologyUpdated);
  }

  void _onTopologyUpdated() {
    if (!mounted) return;
    if (_ownsTopology) {
      NetTraceAppState.instance.setSandboxTopologyJson(_topology.toJson());
    }
    final pdu = _topology.activePdu;
    if (pdu != null && pdu.id != _lastAnimatedPduId) {
      _lastAnimatedPduId = pdu.id;
      _pduAnimController
        ..reset()
        ..forward();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _topology.removeListener(_onTopologyUpdated);
    if (_ownsTopology) {
      _topology.dispose();
    }
    _pduAnimController.dispose();
    _viewController.dispose();
    super.dispose();
  }

  void _setMode(SandboxToolMode mode) {
    setState(() {
      _toolMode = mode;
      _pendingSourceDeviceId = null;
      _pendingSourcePortName = null;
      switch (mode) {
        case SandboxToolMode.select:
          _statusBanner = 'Select mode: tap a device to open CLI/Desktop, or drag to move.';
          break;
        case SandboxToolMode.connect:
          _statusBanner =
              'Connect (${_selectedCable.label}): tap first device.';
          break;
        case SandboxToolMode.pdu:
          _statusBanner = 'Simple PDU: tap source host, then tap destination.';
          break;
        case SandboxToolMode.delete:
          _statusBanner = 'Delete mode: tap a device or cable tag to remove it.';
          break;
      }
    });
  }

  void _spawnDevice(DeviceType type) {
    final offsetStep = (_spawnStagger++ % 6) * 26.0;
    final pos = Offset(260 + offsetStep, 180 + (offsetStep * 0.6));
    final created = _topology.addDevice(type, pos);
    setState(() {
      _toolMode = SandboxToolMode.select;
      _statusBanner =
          'Added ${created.hostname} (${type.modelLabel}). Tap it to configure.';
    });
  }

  Future<String?> _pickPortDialog(NetworkDevice dev, CableType cable) async {
    final availablePorts = dev.ports.where((p) {
      if (p.connectedLinkId != null) return false;
      if (cable == CableType.console) {
        return p.isConsole;
      }
      return !p.isConsole;
    }).toList();

    if (availablePorts.isEmpty) {
      setState(() {
        _statusBanner = '${dev.hostname} has no free compatible ports.';
      });
      return null;
    }

    return showGameDialog<String>(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320, maxHeight: 320),
            child: CustomPaint(
              painter: const PixelChamferPainter(
                fillColor: Color(0xFF101726),
                borderColor: Color(0xFFF3A833),
                notchSize: 4,
                borderWidth: 2,
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'SELECT PORT: ${dev.hostname}',
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Color(0xFFF3A833),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: availablePorts.length,
                        itemBuilder: (context, index) {
                          final p = availablePorts[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: CyberButton(
                              label: p.name,
                              height: 34,
                              showChevron: true,
                              onTap: () => Navigator.of(ctx).pop(p.name),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleDeviceTap(NetworkDevice device) async {
    switch (_toolMode) {
      case SandboxToolMode.select:
        await showDeviceInspectorModal(
          context: context,
          topology: _topology,
          device: device,
        );
        break;

      case SandboxToolMode.delete:
        _topology.removeDevice(device.id);
        setState(() {
          _statusBanner = 'Removed ${device.hostname}.';
        });
        break;

      case SandboxToolMode.pdu:
        if (_pendingSourceDeviceId == null) {
          setState(() {
            _pendingSourceDeviceId = device.id;
            _statusBanner =
                'PDU source: ${device.hostname}. Tap destination device.';
          });
        } else {
          final srcId = _pendingSourceDeviceId!;
          _pendingSourceDeviceId = null;
          if (srcId == device.id) {
            setState(() => _statusBanner = 'PDU cancelled.');
            return;
          }
          var delivered = false;
          final summary = _topology.sendSimplePdu(srcId, device.id,
            onSuccessfulPing: (_) => delivered = true,
          );
          GameSfx.playPacketResult(delivered);
          setState(() => _statusBanner = summary);
        }
        break;

      case SandboxToolMode.connect:
        if (_pendingSourceDeviceId == null) {
          String? chosenPort;
          if (_selectedCable != CableType.auto) {
            chosenPort = await _pickPortDialog(device, _selectedCable);
            if (chosenPort == null) return;
          }
          setState(() {
            _pendingSourceDeviceId = device.id;
            _pendingSourcePortName = chosenPort;
            _statusBanner =
                'Cable from ${device.hostname}${chosenPort != null ? ' ($chosenPort)' : ''}: tap target device.';
          });
        } else {
          final srcId = _pendingSourceDeviceId!;
          final srcPort = _pendingSourcePortName;
          _pendingSourceDeviceId = null;
          _pendingSourcePortName = null;

          if (srcId == device.id) {
            setState(() => _statusBanner = 'Connection cancelled.');
            return;
          }

          String? dstPort;
          if (_selectedCable != CableType.auto) {
            dstPort = await _pickPortDialog(device, _selectedCable);
            if (dstPort == null) return;
          }

          final err = _topology.connectDevices(
            deviceAId: srcId,
            deviceBId: device.id,
            requestedCable: _selectedCable,
            portAName: srcPort,
            portBName: dstPort,
          );
          final fault = err == null ? _topology.linkFaultTag(_topology.links.last) : null;
          (err != null || fault == 'LINK DOWN'
              ? GameSfx.retry : GameSfx.cable).play();
          setState(() {
            _statusBanner = err ??
                (_topology.eventLog.isNotEmpty
                    ? _topology.eventLog.first
                    : 'Connected.');
          });
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SandboxTopology>.value(
      value: _topology,
      child: Scaffold(
        backgroundColor: const Color(0xFF090E1A),
        resizeToAvoidBottomInset: false,
        body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Top Packet Tracer Mobile Toolbar ──
            GameEntrance(
              from: const Offset(0, -16),
              child: _buildTopToolbar(),
            ),

            // ── Main Interactive Topology Canvas ──
            Expanded(
              child: Stack(
                children: [
                  InteractiveViewer(
                    transformationController: _viewController,
                    constrained: false,
                    minScale: 0.55,
                    maxScale: 2.2,
                    boundaryMargin: const EdgeInsets.all(240),
                    child: SizedBox(
                      width: 1400,
                      height: 820,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // 1. Blueprint Grid + Cables + Link LEDs
                          Positioned.fill(
                            child: CustomPaint(
                              painter: CiscoTopologyCanvasPainter(
                                topology: _topology,
                              ),
                            ),
                          ),

                          // 2. Cable Midpoint Delete Badges (visible in Delete mode)
                          if (_toolMode == SandboxToolMode.delete)
                            ..._topology.links.map(_buildLinkDeleteHandle),

                          // 3. Device Sprites & Labels
                          ..._topology.devices.map(_buildDeviceNode),

                          // 4. Animated Hop-by-Hop PDU Envelope
                          if (_topology.activePdu != null)
                            _buildAnimatedPdu(_topology.activePdu!),
                        ],
                      ),
                    ),
                  ),

                  // Floating Live Status Strip (Top-Left of Canvas)
                  Positioned(
                    left: 10,
                    top: 8,
                    right: 10,
                    child: IgnorePointer(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xDD101726),
                            border: Border.all(
                              color: const Color(0xFF2B3550),
                              width: 1.5,
                            ),
                          ),
                          child: NetworkStatusMessage(_statusBanner),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Bottom Collapsible Device & Cable Picker ──
            GameDrawer(
              open: _showDrawer,
              child: GameEntrance(order: 2, child: _buildBottomPicker()),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildTopToolbar() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0B1220),
        border: Border(
          bottom: BorderSide(color: Color(0xFF233047), width: 1.5),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _ToolbarButton(
              label: '< MENU',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 8),
            Container(width: 1.5, height: 22, color: const Color(0xFF2B3550)),
            const SizedBox(width: 8),
            _ToolbarButton(
              label: 'SELECT',
              active: _toolMode == SandboxToolMode.select,
              onTap: () => _setMode(SandboxToolMode.select),
            ),
            const SizedBox(width: 6),
            _ToolbarButton(
              label: 'CABLE: ${_selectedCable.label.toUpperCase()}',
              active: _toolMode == SandboxToolMode.connect,
              onTap: () {
                setState(() => _drawerCategory = DrawerCategory.cables);
                _setMode(SandboxToolMode.connect);
              },
            ),
            const SizedBox(width: 6),
            _ToolbarButton(
              label: 'PDU PING',
              iconAsset: 'assets/sandbox/pdu_envelope.png',
              active: _toolMode == SandboxToolMode.pdu,
              onTap: () => _setMode(SandboxToolMode.pdu),
            ),
            const SizedBox(width: 6),
            _ToolbarButton(
              label: 'DELETE',
              active: _toolMode == SandboxToolMode.delete,
              danger: true,
              onTap: () => _setMode(SandboxToolMode.delete),
            ),
            const SizedBox(width: 10),
            Container(width: 1.5, height: 22, color: const Color(0xFF2B3550)),
            const SizedBox(width: 10),
            _ToolbarButton(
              label: '+30S STP',
              accentColor: const Color(0xFF38E8FF),
              onTap: () {
                _topology.fastForwardTime();
                setState(() {
                  _statusBanner = 'Fast-forwarded switch port convergence (+30s).';
                });
              },
            ),
            const SizedBox(width: 6),
            _ToolbarButton(
              label: 'SAMPLE LAB',
              onTap: () {
                _topology.loadSampleLab();
                setState(() {
                  _pendingSourceDeviceId = null;
                  _statusBanner =
                      'Loaded dual-LAN CCNA sample lab (Router0, Switch0, DHCP/DNS Server0, PCs).';
                });
              },
            ),
            const SizedBox(width: 6),
            _ToolbarButton(
              label: 'PRESETS',
              accentColor: const Color(0xFFF3A833),
              onTap: _openPresetsDialog,
            ),
            const SizedBox(width: 6),
            _ToolbarButton(
              label: 'CLEAR',
              onTap: () {
                _topology.clearCanvas();
                setState(() {
                  _pendingSourceDeviceId = null;
                  _statusBanner =
                      'Workspace cleared. Tap devices in the bottom tray to add hardware.';
                });
              },
            ),
            const SizedBox(width: 6),
            _ToolbarButton(
              label: _showDrawer ? 'HIDE TRAY' : 'SHOW TRAY',
              onTap: () => setState(() => _showDrawer = !_showDrawer),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPresetsDialog() async {
    final nameCtrl = TextEditingController();
    var presets = await SandboxPresetsService.instance.listPresets();
    if (!mounted) {
      nameCtrl.dispose();
      return;
    }
    await showGameDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF10182B),
          title: const Text(
            'SANDBOX PRESETS',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFF3A833),
              fontSize: 13,
            ),
          ),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: nameCtrl,
                          maxLength: 48,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            counterText: '',
                            labelText: 'Preset name',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          final clean = nameCtrl.text.trim();
                          if (clean.isEmpty) return;
                          await SandboxPresetsService.instance.savePreset(
                            name: clean,
                            topology: _topology.toJson(),
                          );
                          nameCtrl.clear();
                          final refreshed = await SandboxPresetsService.instance
                              .listPresets();
                          if (ctx.mounted) {
                            setDialogState(() => presets = refreshed);
                          }
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (presets.isEmpty)
                    const Text(
                      'No saved presets yet.',
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                    )
                  else
                    for (final preset in presets)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF152038),
                          border: Border.all(color: const Color(0xFF2B3B56)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    preset.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${preset.deviceCount} devices · ${preset.linkCount} links',
                                    style: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _topology.loadFromJson(preset.topology);
                                if (mounted) {
                                  setState(() {
                                    _pendingSourceDeviceId = null;
                                    _statusBanner =
                                        'Loaded preset "${preset.name}".';
                                  });
                                }
                                Navigator.of(ctx).pop();
                              },
                              child: const Text('Load'),
                            ),
                            IconButton(
                              tooltip: 'Delete preset',
                              onPressed: () async {
                                await SandboxPresetsService.instance
                                    .deletePreset(presetId: preset.id);
                                final refreshed = await SandboxPresetsService
                                    .instance
                                    .listPresets();
                                if (ctx.mounted) {
                                  setDialogState(() => presets = refreshed);
                                }
                              },
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
  }

  Widget _buildDeviceNode(NetworkDevice dev) {
    final bool isSelectedSource = _pendingSourceDeviceId == dev.id;

    return Positioned(
      left: dev.position.dx - 46,
      top: dev.position.dy - 34,
      width: 92,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleDeviceTap(dev),
        onPanUpdate: _toolMode == SandboxToolMode.select
            ? (details) {
                final scale = _viewController.value.getMaxScaleOnAxis();
                _topology.moveDevice(
                  dev.id,
                  dev.position + (details.delta / scale),
                );
              }
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: isSelectedSource
                  ? BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFFF3A833),
                        width: 2,
                      ),
                      color: const Color(0x33F3A833),
                    )
                  : null,
              child: Opacity(
                opacity: dev.poweredOn ? 1.0 : 0.45,
                child: Image.asset(
                  dev.type.assetPath,
                  width: 64,
                  height: 48,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              color: const Color(0xCC090E1A),
              child: Text(
                dev.hostname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Silkscreen',
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              dev.poweredOn ? dev.primaryIpSummary : 'POWER OFF',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'monospace',
                color: dev.poweredOn
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFFF87171),
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkDeleteHandle(NetworkLink link) {
    final devA = _topology.getDevice(link.deviceAId);
    final devB = _topology.getDevice(link.deviceBId);
    if (devA == null || devB == null) return const SizedBox.shrink();

    final mid = computeLinkMidpoint(_topology, link);

    return Positioned(
      left: mid.dx - 13,
      top: mid.dy - 11,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _topology.removeLink(link.id);
          GameSfx.unplug.play();
          setState(() => _statusBanner = 'Removed cable.');
        },
        child: Container(
          width: 26,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF7F1D1D),
            border: Border.all(color: const Color(0xFFF87171), width: 1.5),
          ),
          child: const Text(
            'X',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedPdu(AnimatedPdu pdu) {
    return AnimatedBuilder(
      animation: _pduAnimController,
      builder: (context, _) {
        final pts = <Offset>[];
        for (final id in pdu.devicePath) {
          final dev = _topology.getDevice(id);
          if (dev != null) pts.add(dev.position);
        }
        if (pts.length < 2) return const SizedBox.shrink();

        final segments = pts.length - 1;
        final scaled = (_pduAnimController.value * segments).clamp(
          0.0,
          segments.toDouble() - 0.0001,
        );
        final segIdx = scaled.floor();
        final localT = scaled - segIdx;
        final pos = Offset.lerp(pts[segIdx], pts[segIdx + 1], localT)!;

        return Positioned(
          left: pos.dx - 18,
          top: pos.dy - 22,
          child: IgnorePointer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/sandbox/pdu_envelope.png',
                  width: 28,
                  height: 28,
                  filterQuality: FilterQuality.none,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  color: pdu.success
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB91C1C),
                  child: Text(
                    pdu.protocol,
                    style: const TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Colors.white,
                      fontSize: 8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomPicker() {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const BoxDecoration(
        color: Color(0xFF0B1220),
        border: Border(
          top: BorderSide(color: Color(0xFF233047), width: 1.5),
        ),
      ),
      child: Row(
        children: [
          // Category Tabs (Packet Tracer Bottom-Left Switcher)
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CategoryTab(
                    label: 'NETWORK',
                    active: _drawerCategory == DrawerCategory.network,
                    onTap: () =>
                        setState(() => _drawerCategory = DrawerCategory.network),
                  ),
                  const SizedBox(width: 4),
                  _CategoryTab(
                    label: 'HOSTS',
                    active: _drawerCategory == DrawerCategory.endDevices,
                    onTap: () => setState(
                      () => _drawerCategory = DrawerCategory.endDevices,
                    ),
                  ),
                  const SizedBox(width: 4),
                  _CategoryTab(
                    label: 'CABLES',
                    active: _drawerCategory == DrawerCategory.cables,
                    onTap: () =>
                        setState(() => _drawerCategory = DrawerCategory.cables),
                  ),
                ],
              ),
              const Text(
                'TAP ITEM TO ADD / EQUIP',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: Color(0xFF64748B),
                  fontSize: 8,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Container(width: 1.5, height: 48, color: const Color(0xFF2B3550)),
          const SizedBox(width: 12),

          // Scrollable Tray Items
          Expanded(
            child: GameContentTransition(
              selection: _drawerCategory,
              child: ListView(
                key: PageStorageKey(_drawerCategory),
                scrollDirection: Axis.horizontal,
                children: _buildTrayItems(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTrayItems() {
    switch (_drawerCategory) {
      case DrawerCategory.network:
      case DrawerCategory.endDevices:
        final hosts = _drawerCategory == DrawerCategory.endDevices;
        return [
          for (final type in DeviceType.values.where((type) => type.isEndDevice == hosts))
            _TraySpriteCard(
              assetPath: type.assetPath,
              label: type == DeviceType.router1941 ? 'Branch Router' : type.defaultPrefix,
              onTap: () => _spawnDevice(type),
            ),
        ];
      case DrawerCategory.cables:
        return CableType.values.map((cable) {
          final selected =
              _toolMode == SandboxToolMode.connect && _selectedCable == cable;
          return _TraySpriteCard(
            assetPath: cable.assetPath,
            label: cable.label,
            selected: selected,
            onTap: () {
              setState(() => _selectedCable = cable);
              _setMode(SandboxToolMode.connect);
            },
          );
        }).toList();
    }
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.label,
    required this.onTap,
    this.active = false,
    this.danger = false,
    this.accentColor,
    this.iconAsset,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool danger;
  final Color? accentColor;
  final String? iconAsset;

  @override
  Widget build(BuildContext context) {
    final Color borderColor = active
        ? (danger ? const Color(0xFFEF4444) : const Color(0xFFF3A833))
        : (accentColor ?? const Color(0xFF546082));
    final Color fillColor = active
        ? (danger ? const Color(0xFF450A0A) : const Color(0xFF1E293B))
        : const Color(0xFF141C2E);

    return GamePressable(
      onTap: onTap,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: borderColor, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconAsset != null) ...[
              Image.asset(
                iconAsset!,
                width: 14,
                height: 14,
                filterQuality: FilterQuality.none,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: active ? Colors.white : (accentColor ?? const Color(0xFFCBD5E1)),
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF1E293B) : const Color(0xFF0F182B),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: active ? const Color(0xFFFBBF24) : const Color(0xFF3B4D6B),
            width: 1.3,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: active ? Colors.white : const Color(0xFF94A3B8),
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _TraySpriteCard extends StatelessWidget {
  const _TraySpriteCard({
    required this.assetPath,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String assetPath;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GamePressable(
        onTap: onTap,
        child: Container(
          width: 96,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF1E293B) : const Color(0xFF141C2E),
            border: Border.all(
              color: selected
                  ? const Color(0xFFF3A833)
                  : const Color(0xFF546082),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: selected ? const Color(0xFFF3A833) : Colors.white,
                  fontSize: 8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

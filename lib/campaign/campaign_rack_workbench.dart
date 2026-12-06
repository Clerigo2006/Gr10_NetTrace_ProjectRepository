import 'package:nettrace_development/services/game_audio_service.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/sandbox/cisco_canvas_painter.dart';
import 'package:nettrace_development/sandbox/device_inspector_modal.dart';
import 'package:nettrace_development/sandbox/network_engine.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

enum _WorkbenchMode {
  select,
  connect,
  pdu,
  unplug,
}

enum _WorkbenchTrayTab {
  cables,
  hardware,
}

/// Interactive Cisco Packet Tracer rack workbench for Oroquieta Campaign tasks.
class CampaignRackWorkbenchScreen extends StatefulWidget {
  const CampaignRackWorkbenchScreen({
    super.key,
    required this.controller,
    required this.rackId,
  });

  final OroquietaCampaignController controller;
  final String rackId;

  @override
  State<CampaignRackWorkbenchScreen> createState() =>
      _CampaignRackWorkbenchScreenState();
}

class _CampaignRackWorkbenchScreenState
    extends State<CampaignRackWorkbenchScreen>
    with SingleTickerProviderStateMixin {
  final TransformationController _viewController = TransformationController();
  final GlobalKey _canvasKey = GlobalKey();

  _WorkbenchMode _mode = _WorkbenchMode.select;
  _WorkbenchTrayTab _trayTab = _WorkbenchTrayTab.cables;
  CableType _selectedCable = CableType.straightThrough;
  bool _scopeCampus = false;
  bool _showTasks = true;
  int _hintTier = 0; // 0=OFF, 1=Concept, 2=Target, 3=CLI
  bool _showTray = true;

  String? _pendingSourceDeviceId;
  String? _pendingSourcePortName;
  String _statusBanner =
      'Tap a device for IP/CLI, or pick a cable below to wire ports.';
  int _lastCompletedStepCount = -1;

  late final AnimationController _pduAnimController;
  String? _lastAnimatedPduId;

  bool get _isTutorial => widget.rackId == 'rack_tutorial';

  SandboxTopology get _activeTopology =>
      _isTutorial ? widget.controller.practiceTopology : widget.controller.topology;

  @override
  void initState() {
    super.initState();
    _pduAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          Future<void>.delayed(const Duration(milliseconds: 350), () {
            if (mounted) {
              _activeTopology.clearActivePdu();
            }
          });
        }
      });

    if (!_isTutorial && widget.controller.chapterIndex >= 6) {
      widget.controller.ensureChapter5Vlan20Feed();
    }
    _activeTopology.addListener(_onTopologyUpdated);
    widget.controller.addListener(_onControllerUpdated);
    final initialSteps = _isTutorial
        ? _tutorialSteps(widget.controller)
        : widget.controller.currentChapterSteps();
    _lastCompletedStepCount = initialSteps.where((s) => s.completed).length;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _centerOnVisibleDevices();
    });
  }

  void _onTopologyUpdated() {
    if (!mounted) return;
    final pdu = _activeTopology.activePdu;
    if (pdu != null && pdu.id != _lastAnimatedPduId) {
      _lastAnimatedPduId = pdu.id;
      _pduAnimController
        ..reset()
        ..forward();
    }
    _checkStepCelebration();
    setState(() {});
  }

  void _onControllerUpdated() {
    if (!mounted) return;
    _checkStepCelebration();
    setState(() {});
  }

  void _checkStepCelebration() {
    final steps = _isTutorial
        ? _tutorialSteps(widget.controller)
        : widget.controller.currentChapterSteps();
    final done = steps.where((s) => s.completed).length;
    if (_lastCompletedStepCount >= 0 && done > _lastCompletedStepCount) {
      _statusBanner = done >= steps.length
          ? 'ALL ${steps.length} STEPS VERIFIED! Rack is online!'
          : 'STEP $done/${steps.length} CLEARED! Next task highlighted below.';
    }
    _lastCompletedStepCount = done;
  }

  List<String> _suggestedCommandsForDevice(
    NetworkDevice device,
    List<ChapterStepCheck> pendingTasks,
  ) {
    final cmds = <String>[];
    final hostLower = device.hostname.toLowerCase();
    final isHost =
        device.type == DeviceType.pc ||
        device.type == DeviceType.laptop ||
        device.type == DeviceType.server;
    for (final step in pendingTasks) {
      final raw = step.cliHint;
      if (raw == null || raw.trim().isEmpty) continue;
      for (final part in raw.split(RegExp(r'[;\n]|->|→'))) {
        final clean = part.trim();
        if (clean.isEmpty) continue;
        final lower = clean.toLowerCase();
        if (isHost) {
          if (lower.startsWith('ping ') ||
              lower.startsWith('ipconfig') ||
              lower.startsWith('nslookup') ||
              lower.startsWith('arp')) {
            if (!cmds.contains(clean)) cmds.add(clean);
          }
        } else {
          if (!lower.startsWith('ping 192.168.') ||
              step.description.toLowerCase().contains(hostLower)) {
            if (!cmds.contains(clean)) cmds.add(clean);
          }
        }
      }
    }
    return cmds.take(5).toList();
  }

  void _focusOnNextStep(ChapterStepCheck nextStep) {
    final lower = nextStep.description.toLowerCase();
    if (lower.contains('cable') ||
        lower.contains('wire') ||
        lower.contains('connect ') ||
        lower.contains('straight-through') ||
        lower.contains('cross-over')) {
      setState(() {
        _mode = _WorkbenchMode.connect;
        _showTray = true;
        _trayTab = _WorkbenchTrayTab.cables;
        if (lower.contains('cross-over') || lower.contains('crossover')) {
          _selectedCable = CableType.crossOver;
        } else if (lower.contains('console')) {
          _selectedCable = CableType.console;
        } else {
          _selectedCable = CableType.straightThrough;
        }
        _statusBanner =
            'CABLE READY: Tap source device, then destination port.';
      });
      return;
    }
    _centerOnVisibleDevices();
    setState(() {
      _mode = _WorkbenchMode.select;
      _statusBanner = nextStep.targetHint ?? nextStep.description;
    });
  }

  @override
  void dispose() {
    _activeTopology.removeListener(_onTopologyUpdated);
    widget.controller.removeListener(_onControllerUpdated);
    _pduAnimController.dispose();
    _viewController.dispose();
    super.dispose();
  }

  String get _rackBadgeTitle {
    switch (widget.rackId) {
      case 'rack_tutorial':
        return 'PRACTICE LAB';
      case 'rack_bsit':
        return 'BSIT MDF';
      case 'rack_bfpt':
        return 'BFPT CABINET';
      case 'rack_registrar':
        return 'REGISTRAR RACK';
      case 'rack_faculty':
        return 'FACULTY CASE LABS';
      case 'rack_btled':
        return 'BTLED RACK';
      case 'rack_admin':
        return 'ADMIN RACK';
      case 'rack_sec_ops':
        return 'SEC OPS RACK';
      default:
        return 'CAMPUS RACK';
    }
  }

  Set<String> get _visibleDeviceIds {
    if (_isTutorial) {
      return _activeTopology.devices.map((d) => d.id).toSet();
    }
    if (_scopeCampus) {
      return widget.controller.topology.devices.map((d) => d.id).toSet();
    }
    return widget.controller.deviceIdsForRack(widget.rackId);
  }

  List<BlueprintZoneBox> _visibleZones(Set<String> visibleIds) {
    if (_isTutorial) {
      return const [
        BlueprintZoneBox(
          rect: Rect.fromLTWH(80, 90, 520, 220),
          label: 'WHITE ROOM PRACTICE BENCH',
          borderColor: Color(0xFF38E8FF),
        ),
      ];
    }
    final c = widget.controller;
    final List<BlueprintZoneBox> boxes = [];
    if (_scopeCampus || widget.rackId == 'rack_bsit') {
      boxes.add(
        const BlueprintZoneBox(
          rect: Rect.fromLTWH(40, 50, 440, 265),
          label: 'BSIT MDF & LAB',
          borderColor: Color(0xFF38E8FF),
        ),
      );
    }
    if (_scopeCampus ||
        widget.rackId == 'rack_registrar' ||
        visibleIds.contains(c.registrarPcId)) {
      boxes.add(
        const BlueprintZoneBox(
          rect: Rect.fromLTWH(510, 45, 225, 165),
          label: 'REGISTRAR',
          borderColor: Color(0xFFF3A833),
        ),
      );
    }
    if (_scopeCampus || widget.rackId == 'rack_bfpt') {
      boxes.add(
        const BlueprintZoneBox(
          rect: Rect.fromLTWH(340, 250, 160, 240),
          label: 'BFPT WORKSHOP',
          borderColor: Color(0xFF4ADE80),
        ),
      );
    }
    if (_scopeCampus || widget.rackId == 'rack_faculty') {
      boxes.add(
        const BlueprintZoneBox(
          rect: Rect.fromLTWH(740, 85, 340, 265),
          label: 'INSTRUCTOR CASE LABS',
          borderColor: Color(0xFF60A5FA),
        ),
      );
    }
    if (_scopeCampus || widget.rackId == 'rack_btled') {
      boxes.add(
        const BlueprintZoneBox(
          rect: Rect.fromLTWH(525, 355, 440, 135),
          label: 'BTLED WORKSHOP',
          borderColor: Color(0xFFF59E0B),
        ),
      );
    }
    if (_scopeCampus || widget.rackId == 'rack_admin') {
      boxes.add(
        const BlueprintZoneBox(
          rect: Rect.fromLTWH(515, 220, 225, 185),
          label: 'ADMIN BUILDING',
          borderColor: Color(0xFFF3A833),
        ),
      );
    }
    if (_scopeCampus || widget.rackId == 'rack_sec_ops') {
      boxes.add(
        const BlueprintZoneBox(
          rect: Rect.fromLTWH(890, 275, 175, 135),
          label: 'SEC OPS BENCH',
          borderColor: Color(0xFFEF4444),
        ),
      );
    }
    return boxes;
  }

  void _centerOnVisibleDevices() {
    final renderBox =
        _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final viewport = renderBox.size;
    final visibleIds = _visibleDeviceIds;
    final devices = _activeTopology.devices
        .where((d) => visibleIds.contains(d.id))
        .toList();
    if (devices.isEmpty) return;

    double minX = devices.first.position.dx;
    double maxX = devices.first.position.dx;
    double minY = devices.first.position.dy;
    double maxY = devices.first.position.dy;
    for (final dev in devices) {
      minX = min(minX, dev.position.dx);
      maxX = max(maxX, dev.position.dx);
      minY = min(minY, dev.position.dy);
      maxY = max(maxY, dev.position.dy);
    }

    if (widget.rackId == 'rack_btled' &&
        widget.controller.btledRouterId == null) {
      minX = min(minX, 600);
      maxX = max(maxX, 600);
      minY = min(minY, 420);
      maxY = max(maxY, 420);
    }

    final double drawerReserve =
        _showTasks ? (viewport.width >= 680 ? 244.0 : 204.0) : 0.0;
    final double usableWidth = max(180.0, viewport.width - drawerReserve);

    final double boundsW = max(180.0, (maxX - minX) + 160.0);
    final double boundsH = max(140.0, (maxY - minY) + 120.0);
    final double scaleX = usableWidth / boundsW;
    final double scaleY = viewport.height / boundsH;
    final double scale = min(scaleX, scaleY).clamp(0.58, 1.0);

    final double cx = (minX + maxX) / 2.0;
    final double cy = (minY + maxY) / 2.0;
    final double tx = usableWidth / 2.0 - cx * scale;
    final double ty = viewport.height / 2.0 - cy * scale;

    _viewController.value = Matrix4(
      scale, 0, 0, 0,
      0, scale, 0, 0,
      0, 0, 1, 0,
      tx, ty, 0, 1,
    );
  }

  void _setMode(_WorkbenchMode mode) {
    setState(() {
      _mode = mode;
      _pendingSourceDeviceId = null;
      _pendingSourcePortName = null;
      switch (mode) {
        case _WorkbenchMode.select:
          _statusBanner =
              'Tap a device for IP/CLI, or pick a cable below to wire ports.';
          break;
        case _WorkbenchMode.connect:
          _statusBanner =
              'Cable (${_selectedCable.label}): tap first device port.';
          break;
        case _WorkbenchMode.pdu:
          _statusBanner = 'Simple PDU: tap source host, then tap destination.';
          break;
        case _WorkbenchMode.unplug:
          _statusBanner = 'Unplug mode: tap a red X on any cable to remove it.';
          break;
      }
    });
  }

  String _cableShortTag(CableType cable) {
    switch (cable) {
      case CableType.straightThrough:
        return 'STR';
      case CableType.crossOver:
        return 'XVR';
      case CableType.console:
        return 'CON';
      case CableType.auto:
        return 'AUTO';
    }
  }

  Future<String?> _pickPortDialog(NetworkDevice dev, CableType cable) async {
    final availablePorts = dev.ports.where((p) {
      if (p.connectedLinkId != null) return false;
      if (!_isTutorial && widget.controller.chapterIndex < 6) {
        if (dev.id == widget.controller.bsitServerId &&
            p.name == 'FastEthernet1') {
          return false;
        }
        if (dev.id == widget.controller.bsitSwitchId &&
            p.name == 'FastEthernet0/4') {
          return false;
        }
      }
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
            constraints: const BoxConstraints(maxWidth: 340, maxHeight: 330),
            child: PixelHudPanel(
              fillColor: HudPalette.bgCard,
              borderColor: HudPalette.amber,
              notchSize: 4,
              borderWidth: 2,
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'PORT: ${dev.hostname}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Silkscreen',
                            color: HudPalette.amber,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      GamePressable(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          color: HudPalette.bgSlot,
                          child: const Text(
                            'X',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: availablePorts.length,
                      itemBuilder: (context, index) {
                        final p = availablePorts[index];
                        String tag = '';
                        Color tagColor = HudPalette.cyan;
                        if (dev.hostname == 'BSIT-Server' &&
                            p.name == 'FastEthernet0') {
                          tag = p.hasIp ? 'LAN · ${p.ipAddress}' : 'CH.1 LAN';
                        } else if (dev.hostname == 'BSIT-Server' &&
                            p.name == 'FastEthernet1') {
                          tag = 'CH.5 VLAN 20 · ${p.ipAddress}';
                          tagColor = HudPalette.amber;
                        } else if (p.mode == PortMode.trunk) {
                          tag = 'TRUNK';
                        } else if (p.accessVlan != 1) {
                          tag = 'VLAN ${p.accessVlan}';
                          tagColor = HudPalette.amber;
                        } else if (p.hasIp) {
                          tag = p.ipAddress;
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: GamePressable(
                            onTap: () => Navigator.of(ctx).pop(p.name),
                            child: PixelHudPanel(
                              fillColor: HudPalette.bgSlot,
                              borderColor: HudPalette.borderSlate,
                              notchSize: 2,
                              borderWidth: 1.2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontFamily: 'Silkscreen',
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (tag.isNotEmpty)
                                    Text(
                                      tag,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        color: tagColor,
                                        fontSize: 9.5,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleDeviceTap(NetworkDevice device) async {
    final c = widget.controller;
    final topo = _activeTopology;
    switch (_mode) {
      case _WorkbenchMode.select:
        final pending = (_isTutorial ? _tutorialSteps(c) : c.currentChapterSteps())
            .where((s) => !s.completed)
            .toList();
        await showDeviceInspectorModal(
          context: context,
          topology: topo,
          device: device,
          onSuccessfulPing: c.recordSuccessfulPing,
          suggestedCommands: _suggestedCommandsForDevice(device, pending),
        );
        if (!mounted) return;
        setState(() {});
        break;

      case _WorkbenchMode.unplug:
        setState(() {
          _statusBanner = 'Tap a red X badge on a cable line to unplug it.';
        });
        break;

      case _WorkbenchMode.pdu:
        if (_pendingSourceDeviceId == null) {
          setState(() {
            _pendingSourceDeviceId = device.id;
            _statusBanner =
                'PDU source: ${device.hostname}. Tap destination host.';
          });
        } else {
          final srcId = _pendingSourceDeviceId!;
          _pendingSourceDeviceId = null;
          if (srcId == device.id) {
            setState(() => _statusBanner = 'PDU cancelled.');
            return;
          }
          var delivered = false;
          final summary = topo.sendSimplePdu(
            srcId,
            device.id,
            onSuccessfulPing: (targetIp) {
              delivered = true;
              c.recordSuccessfulPing(srcId, targetIp);
            },
          );
          GameSfx.playPacketResult(delivered);
          if (_isTutorial) {
            c.recordPracticePdu(srcId, device.id, summary);
          }
          setState(() => _statusBanner = summary);
        }
        break;

      case _WorkbenchMode.connect:
        if (_pendingSourceDeviceId == null) {
          final chosenPort = await _pickPortDialog(device, _selectedCable);
          if (chosenPort == null || !mounted) return;
          setState(() {
            _pendingSourceDeviceId = device.id;
            _pendingSourcePortName = chosenPort;
            _statusBanner =
                'Cable from ${device.hostname} ($chosenPort): tap target device.';
          });
        } else {
          final srcId = _pendingSourceDeviceId!;
          final srcPort = _pendingSourcePortName!;
          _pendingSourceDeviceId = null;
          _pendingSourcePortName = null;

          if (srcId == device.id) {
            setState(() => _statusBanner = 'Connection cancelled.');
            return;
          }

          final dstPort = await _pickPortDialog(device, _selectedCable);
          if (dstPort == null || !mounted) return;

          final err = _isTutorial
              ? c.connectPracticeCable(
                  deviceAId: srcId,
                  deviceBId: device.id,
                  cableType: _selectedCable,
                  portAName: srcPort,
                  portBName: dstPort,
                )
              : c.connectCampaignCable(
                  deviceAId: srcId,
                  deviceBId: device.id,
                  cableType: _selectedCable,
                  portAName: srcPort,
                  portBName: dstPort,
                );
          if (err != null) {
            GameSfx.retry.play();
            setState(() => _statusBanner = err);
            return;
          }

          final srcDev = topo.getDevice(srcId)!;
          final sameMdi = srcDev.type.isMdi == device.type.isMdi;
          if (_selectedCable != CableType.console &&
              sameMdi &&
              _selectedCable != CableType.crossOver) {
            GameSfx.retry.play();
            setState(() {
              _statusBanner =
                  '[L1] Link RED: like devices require a Cross-Over cable.';
            });
          } else if (_selectedCable != CableType.console &&
              !sameMdi &&
              _selectedCable != CableType.straightThrough) {
            GameSfx.retry.play();
            setState(() {
              _statusBanner =
                  '[L1] Link RED: unlike devices require a Straight-Through cable.';
            });
          } else {
            GameSfx.cable.play();
            final involvesSwitch = srcDev.type == DeviceType.switch2960 ||
                device.type == DeviceType.switch2960;
            setState(() {
              _statusBanner = involvesSwitch
                  ? 'Connected ${srcDev.hostname}($srcPort) to ${device.hostname}($dstPort). Port converging.'
                  : 'Connected ${srcDev.hostname}($srcPort) to ${device.hostname}($dstPort).';
            });
          }
        }
        break;
    }
  }

  List<ChapterStepCheck> _tutorialSteps(OroquietaCampaignController c) {
    final step = c.tutorialStep;
    final buildingLink = step == WhiteRoomStep.link;
    final testing = step == WhiteRoomStep.test;
    return [
      if (buildingLink || !c.practiceServerOn)
        ChapterStepCheck(
          description: 'Tap SELECT, then Server. Tap PWR: OFF to turn it on.',
          completed: c.practiceServerOn,
          conceptHint: 'A device needs power to send or receive traffic.',
        ),
      if (buildingLink || !c.practicePcWired)
        ChapterStepCheck(
          description: 'Pick Straight-Through. Connect Computer (FastEthernet0) to Switch (FastEthernet0/1).',
          completed: c.practicePcWired,
          conceptHint: 'Use a straight-through cable to connect a computer to a switch.',
        ),
      if (buildingLink || !c.practiceLinkUp)
        ChapterStepCheck(
          description: 'Wait for the Computer link to turn green. Use +30S STP to skip the switch wait.',
          completed: c.practiceLinkUp,
          conceptHint: 'A switch waits before forwarding traffic on a new link. Tap a fault badge for help with a red link.',
        ),
      if (c.practiceServerOn && !c.practiceServerLinkUp)
        const ChapterStepCheck(
          description: 'Connect Server (FastEthernet0) to a free port on Switch with Straight-Through. Wait for a green link.',
          completed: false,
        ),
      if (!buildingLink && (!testing || !c.practicePcAddressSet))
        ChapterStepCheck(
          description: 'Tap SELECT, then Computer. In IP CONFIG, save ${OroquietaCampaignController.practicePcIp} with mask ${OroquietaCampaignController.practiceSubnetMask}.',
          completed: c.practicePcAddressSet,
          conceptHint: 'The address identifies the computer. The mask tells it which addresses share its local network.',
        ),
      if (!buildingLink && !c.practiceServerAddressSet)
        const ChapterStepCheck(
          description: 'Set the Server IP to ${OroquietaCampaignController.practiceServerIp} with mask ${OroquietaCampaignController.practiceSubnetMask}.',
          completed: false,
        ),
      if (testing)
        ChapterStepCheck(
          description: 'Tap PDU PING, then Computer, then Server. Look for SUCCESSFUL.',
          completed: c.practicePduSent,
          conceptHint: 'A ping checks if the server can receive a packet and send a reply.',
          cliHint: 'Tap SELECT, then Computer. Run ipconfig or ping ${OroquietaCampaignController.practiceServerIp} in COMMAND PROMPT.',
        ),
    ];
  }

  void _verifyTask() {
    if (_isTutorial) {
      if (widget.controller.finishPracticeTask()) {
        GameSfx.task.play();
        Navigator.of(context).pop();
      } else {
        GameSfx.retry.play();
        setState(() {
          _showTasks = true;
          _statusBanner = 'Finish the checklist. Check both links if the ping fails.';
        });
      }
      return;
    }
    if (widget.controller.enforceNpcQuestLoop) {
      if (widget.controller.questPhase == ChapterQuestPhase.awaitingAccept) {
        GameSfx.locked.play();
        setState(() {
          _showTasks = true;
          _statusBanner =
              'Talk to ${widget.controller.currentChapterMentorName} first to accept this mission.';
        });
        return;
      }
      if (widget.controller.questPhase == ChapterQuestPhase.readyToTurnIn) {
        Navigator.of(context).pop(const <DialoguePage>[]);
        return;
      }
      final solvedMsg = widget.controller.verifyCurrentChapterTask();
      if (solvedMsg != null) {
        GameSfx.task.play();
        Navigator.of(context).pop(const <DialoguePage>[]);
      } else {
        GameSfx.retry.play();
        setState(() {
          _showTasks = true;
          _statusBanner = widget.controller.diagnoseCurrentChapterFailure();
        });
      }
      return;
    }
    final donePages = widget.controller.tryCompleteCurrentChapter();
    if (donePages != null) {
      GameSfx.task.play();
      Navigator.of(context).pop(donePages);
    } else {
      GameSfx.retry.play();
      setState(() {
        _showTasks = true;
        _statusBanner = widget.controller.diagnoseCurrentChapterFailure();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final topo = _activeTopology;
    final visibleIds = _visibleDeviceIds;
    final visibleDevices =
        topo.devices.where((d) => visibleIds.contains(d.id)).toList();
    final visibleLinks = topo.links
        .where(
          (l) =>
              visibleIds.contains(l.deviceAId) &&
              visibleIds.contains(l.deviceBId),
        )
        .toList();
    final zones = _visibleZones(visibleIds);
    final steps = _isTutorial ? _tutorialSteps(c) : c.currentChapterSteps();
    final doneCount = steps.where((s) => s.completed).length;
    final pendingTasks = steps.where((step) => !step.completed).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF090E1A),
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double drawerWidth =
                constraints.maxWidth >= 680 ? 244.0 : 204.0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GameEntrance(
                  from: const Offset(0, -16),
                  child: _buildToolbar(
                    doneCount: doneCount,
                    totalCount: steps.length,
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Stack(
                          key: _canvasKey,
                          children: [
                            InteractiveViewer(
                              transformationController: _viewController,
                              constrained: false,
                              minScale: 0.55,
                              maxScale: 2.0,
                              boundaryMargin: const EdgeInsets.all(220),
                              child: SizedBox(
                                width: 1120,
                                height: 600,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: CustomPaint(
                                        painter: CiscoTopologyCanvasPainter(
                                          topology: topo,
                                          visibleDeviceIds: visibleIds,
                                          zones: zones,
                                          showFaultBadges:
                                              _mode != _WorkbenchMode.unplug,
                                        ),
                                      ),
                                    ),
                                    if (c.btledRouterId == null &&
                                        (_scopeCampus ||
                                            widget.rackId == 'rack_btled'))
                                      _buildEmptyRouterSlot(),
                                    ...visibleDevices.map((device) {
                                      final name = device.hostname.toLowerCase();
                                      final isTaskDevice = pendingTasks.any(
                                        (step) => step.description.toLowerCase().contains(name),
                                      );
                                      return _buildDeviceNode(device, isTaskDevice: isTaskDevice);
                                    }),
                                    if (_mode == _WorkbenchMode.select)
                                      ...visibleLinks
                                          .map(_buildLinkFaultTapTarget),
                                    if (_mode == _WorkbenchMode.unplug)
                                      ...visibleLinks
                                          .map(_buildLinkUnplugHandle),
                                    if (topo.activePdu != null)
                                      _buildAnimatedPdu(
                                        topo.activePdu!,
                                        topo,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 10,
                              top: 8,
                              right: _showTasks ? drawerWidth + 10 : 28,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  IgnorePointer(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: HudPalette.bgDark,
                                        borderRadius: BorderRadius.circular(9),
                                        border: Border.all(
                                          color: HudPalette.borderSlate,
                                          width: 1.3,
                                        ),
                                      ),
                                      child: Text(
                                        _statusBanner,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: 'Silkscreen',
                                          color: Color(0xFFE2E8F0),
                                          fontSize: 8.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (!_isTutorial && pendingTasks.isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    Container(
                                      key: const Key('live_rack_coach_bar'),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xE80B1426),
                                        borderRadius: BorderRadius.circular(9),
                                        border: Border.all(
                                          color: HudPalette.amber.withValues(
                                            alpha: 0.85,
                                          ),
                                          width: 1.1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              'COACH ${doneCount + 1}/${steps.length}: ${pendingTasks.first.description}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GamePressable(
                                            key: const Key('rack_coach_focus_btn'),
                                            onTap: () => _focusOnNextStep(
                                              pendingTasks.first,
                                            ),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: HudPalette.amber,
                                                borderRadius: BorderRadius.circular(5),
                                              ),
                                              child: const Text(
                                                'FOCUS',
                                                style: TextStyle(
                                                  fontFamily: 'Silkscreen',
                                                  color: Color(0xFF0B1220),
                                                  fontSize: 7.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_showTasks)
                        Positioned(
                          right: 0,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: GestureDetector(
                              key: const Key('workbench_tasks_pull_tab'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() => _showTasks = true),
                              onHorizontalDragEnd: (details) {
                                if ((details.primaryVelocity ?? 0) < -100) {
                                  setState(() => _showTasks = true);
                                }
                              },
                              child: Container(
                                width: 22,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                decoration: const BoxDecoration(
                                  color: Color(0xEB0E1525),
                                  border: Border(
                                    left: BorderSide(
                                      color: HudPalette.amber,
                                      width: 1.5,
                                    ),
                                    top: BorderSide(
                                      color: Color(0xFF2B3550),
                                      width: 1.5,
                                    ),
                                    bottom: BorderSide(
                                      color: Color(0xFF2B3550),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.chevron_left,
                                      color: HudPalette.amber,
                                      size: 15,
                                    ),
                                    Text(
                                      '$doneCount/${steps.length}',
                                      style: const TextStyle(
                                        fontFamily: 'Silkscreen',
                                        color: HudPalette.textPrimary,
                                        fontSize: 6.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      AnimatedPositioned(
                        duration: gameMotionDuration(
                          context,
                          const Duration(milliseconds: 220),
                        ),
                        curve: Curves.easeOutCubic,
                        right: _showTasks ? 0 : -drawerWidth - 6,
                        top: 0,
                        bottom: 0,
                        width: drawerWidth,
                        child: GestureDetector(
                          onHorizontalDragEnd: (details) {
                            if ((details.primaryVelocity ?? 0) > 120) {
                              setState(() => _showTasks = false);
                            }
                          },
                          child: _buildTaskDrawer(
                            width: drawerWidth,
                            steps: steps,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                GameDrawer(
                  open: _showTray,
                  child: GameEntrance(order: 2, child: _buildBottomTray()),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildToolbar({
    required int doneCount,
    required int totalCount,
  }) {
    final c = widget.controller;
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: const BoxDecoration(
        color: Color(0xFF0B1220),
        border: Border(
          bottom: BorderSide(color: Color(0xFF233047), width: 1.5),
        ),
      ),
      child: Row(
        children: [
          _ToolbarIconButton(
            key: const Key('workbench_back_btn'),
            tooltip: 'Back to Room',
            icon: Icons.arrow_back,
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 4),
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 88),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: HudPalette.bgSlot,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _rackBadgeTitle,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Silkscreen',
                    color: HudPalette.amber,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ToolbarIconButton(
                  key: const Key('workbench_select_btn'),
                  tooltip: 'SELECT',
                  icon: Icons.near_me,
                  active: _mode == _WorkbenchMode.select,
                  onTap: () => _setMode(_WorkbenchMode.select),
                ),
                _ToolbarIconButton(
                  key: const Key('workbench_cable_btn'),
                  tooltip: 'CABLE: ${_cableShortTag(_selectedCable)}',
                  iconAsset: _selectedCable.assetPath,
                  badgeText: _cableShortTag(_selectedCable),
                  active: _mode == _WorkbenchMode.connect,
                  onTap: () {
                    setState(() => _trayTab = _WorkbenchTrayTab.cables);
                    _setMode(_WorkbenchMode.connect);
                  },
                ),
                _ToolbarIconButton(
                  key: const Key('workbench_pdu_btn'),
                  tooltip: 'PDU PING',
                  iconAsset: 'assets/sandbox/pdu_envelope.png',
                  active: _mode == _WorkbenchMode.pdu,
                  onTap: () => _setMode(_WorkbenchMode.pdu),
                ),
                _ToolbarIconButton(
                  key: const Key('workbench_unplug_btn'),
                  tooltip: 'UNPLUG',
                  icon: Icons.link_off,
                  active: _mode == _WorkbenchMode.unplug,
                  danger: true,
                  onTap: () => _setMode(_WorkbenchMode.unplug),
                ),
                _ToolbarIconButton(
                  key: const Key('workbench_stp_btn'),
                  tooltip: '+30S STP',
                  icon: Icons.fast_forward,
                  badgeText: '30S',
                  accentColor: HudPalette.cyan,
                  onTap: () {
                    _activeTopology.fastForwardTime();
                    setState(() {
                      _statusBanner =
                          'Fast-forwarded STP switch convergence (+30s).';
                    });
                  },
                ),
                if (!_isTutorial)
                  _ToolbarIconButton(
                    key: const Key('workbench_scope_toggle'),
                    tooltip: _scopeCampus ? 'CAMPUS VIEW' : 'RACK VIEW',
                    icon: _scopeCampus ? Icons.public : Icons.hub,
                    active: _scopeCampus,
                    onTap: () {
                      setState(() => _scopeCampus = !_scopeCampus);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _centerOnVisibleDevices();
                      });
                    },
                  ),
                _ToolbarIconButton(
                  key: const Key('workbench_tasks_toggle'),
                  tooltip: 'TASKS $doneCount/$totalCount',
                  icon: Icons.checklist,
                  badgeText: '$doneCount/$totalCount',
                  active: _showTasks,
                  onTap: () {
                    setState(() => _showTasks = !_showTasks);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _centerOnVisibleDevices();
                    });
                  },
                ),
                _ToolbarIconButton(
                  key: const Key('workbench_tray_toggle'),
                  tooltip: _showTray ? 'HIDE TRAY' : 'SHOW TRAY',
                  icon: Icons.inventory_2_outlined,
                  active: _showTray,
                  onTap: () => setState(() => _showTray = !_showTray),
                ),
              ],
            ),
          ),
          if (!c.isCampaignCompleted) ...[
            const SizedBox(width: 4),
            Tooltip(
              message: _isTutorial ? 'VERIFY PRACTICE' : 'VERIFY TASK',
              waitDuration: const Duration(milliseconds: 220),
              child: GamePressable(
                key: const Key('workbench_verify_btn'),
                onTap: _verifyTask,
                child: Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    color: (doneCount == totalCount && totalCount > 0)
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF141C2E),
                    border: Border.all(color: HudPalette.amber, width: 1.5),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        color: HudPalette.amber,
                        size: 13,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'VERIFY',
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: HudPalette.amber,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyRouterSlot() {
    return Positioned(
      left: 600 - 48,
      top: 420 - 34,
      width: 96,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() {
            _trayTab = _WorkbenchTrayTab.hardware;
            _showTray = true;
            _statusBanner =
                'Tap Spare 2911 in HARDWARE tray to mount BTLED-R2 here.';
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xCC3B1219),
            border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'BURNT 2911',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: Color(0xFFFCA5A5),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'TAP HARDWARE',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: HudPalette.amber,
                  fontSize: 7.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceNode(NetworkDevice dev, {required bool isTaskDevice}) {
    final bool isSelectedSource = _pendingSourceDeviceId == dev.id;
    final topo = _activeTopology;

    return Positioned(
      left: dev.position.dx - 46,
      top: dev.position.dy - 34,
      width: 92,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleDeviceTap(dev),
        onPanUpdate: _mode == _WorkbenchMode.select
            ? (details) {
                final scale = _viewController.value.getMaxScaleOnAxis();
                topo.moveDevice(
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
                        color: HudPalette.amber,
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
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: isTaskDevice ? HudPalette.blue : Colors.white,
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
                    ? HudPalette.textMuted
                    : const Color(0xFFF87171),
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkFaultTapTarget(NetworkLink link) {
    final topo = _activeTopology;
    final detail = topo.diagnoseLinkFault(link);
    if (detail == null) return const SizedBox.shrink();
    final mid = computeLinkMidpoint(topo, link);
    return Positioned(
      left: mid.dx - 38,
      top: mid.dy - 11,
      width: 76,
      height: 22,
      child: GestureDetector(
        key: Key('fault_badge_${link.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _statusBanner = detail),
      ),
    );
  }

  Widget _buildLinkUnplugHandle(NetworkLink link) {
    final c = widget.controller;
    final topo = _activeTopology;
    final devA = topo.getDevice(link.deviceAId);
    final devB = topo.getDevice(link.deviceBId);
    if (devA == null || devB == null) return const SizedBox.shrink();

    final mid = computeLinkMidpoint(topo, link);

    return Positioned(
      left: mid.dx - 13,
      top: mid.dy - 11,
      child: GestureDetector(
        key: Key('unplug_link_${link.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final msg = _isTutorial
              ? c.unplugPracticeCable(link.id)
              : c.unplugCampaignCable(link.id);
          final stillConnected = _activeTopology.links.any((l) => l.id == link.id);
          (stillConnected ? GameSfx.retry : GameSfx.unplug).play();
          setState(() => _statusBanner = msg);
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

  Widget _buildAnimatedPdu(AnimatedPdu pdu, SandboxTopology topo) {
    return AnimatedBuilder(
      animation: _pduAnimController,
      builder: (context, _) {
        final pts = <Offset>[];
        for (final id in pdu.devicePath) {
          final dev = topo.getDevice(id);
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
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

  Widget _buildTaskDrawer({
    required double width,
    required List<ChapterStepCheck> steps,
  }) {
    final c = widget.controller;
    final targets = c.instructionTargets;
    final String hintTag = switch (_hintTier) {
      1 => 'T1:CONCEPT',
      2 => 'T2:TARGET',
      3 => 'T3:CLI',
      _ => 'HINTS',
    };
    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: Color(0xFF0B1220),
        border: Border(
          left: BorderSide(color: Color(0xFF233047), width: 1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _isTutorial
                        ? c.tutorialStep.title
                        : (c.isCampaignCompleted
                            ? 'CAMPUS ONLINE'
                            : 'CH.${c.currentChapter.number} ${c.currentBossLabel}'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Silkscreen',
                      color: HudPalette.amber,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                GamePressable(
                  onTap: () => setState(() => _hintTier = (_hintTier + 1) % 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/portraits/ping.png',
                        width: 16,
                        height: 16,
                        filterQuality: FilterQuality.none,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        hintTag,
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: HudPalette.cyan,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Hide Checklist',
                  child: GamePressable(
                    key: const Key('workbench_tasks_close_handle'),
                    onTap: () => setState(() => _showTasks = false),
                    child: const Icon(
                      Icons.chevron_right,
                      color: HudPalette.textMuted,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: const Color(0xFF24344D)),
          Expanded(
            child: (!_isTutorial && c.isCampaignCompleted)
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: Text(
                      'ALL TWELVE CHAPTERS COMPLETE.',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: HudPalette.green,
                        fontSize: 9,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: steps.length,
                    itemBuilder: (context, idx) {
                      final s = steps[idx];
                      final String? shownHint = switch (_hintTier) {
                        1 => s.conceptHint ?? s.targetHint ?? s.cliHint,
                        2 => s.targetHint ?? s.cliHint ?? s.conceptHint,
                        3 => s.cliHint ?? s.targetHint ?? s.conceptHint,
                        _ => null,
                      };
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: HudPalette.bgSlotMuted,
                          border: Border.all(
                            color: s.completed
                                ? const Color(0xFF22C55E)
                                : HudPalette.blue,
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.completed ? '[OK]' : '[  ]',
                                  style: TextStyle(
                                    fontFamily: 'Silkscreen',
                                    color: s.completed
                                        ? const Color(0xFF22C55E)
                                        : HudPalette.textMuted,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: CampaignInstructionText(
                                    s.description,
                                    targets: targets,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (shownHint != null) ...[
                              const SizedBox(height: 4),
                              CampaignInstructionText(
                                'Hint: $shownHint',
                                targets: targets,
                                style: TextStyle(
                                  fontFamily:
                                      _hintTier == 3 ? 'monospace' : null,
                                  color: HudPalette.amber,
                                  fontSize: 9.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
          if (_isTutorial || !c.isCampaignCompleted)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
              child: GamePressable(
                onTap: _verifyTask,
                child: PixelHudPanel(
                  fillColor: const Color(0xF017253D),
                  borderColor: HudPalette.amber,
                  notchSize: 3,
                  borderWidth: 1.5,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: Text(
                      _isTutorial ? 'VERIFY PRACTICE' : 'VERIFY TASK',
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: HudPalette.amber,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomTray() {
    final c = widget.controller;
    if (_isTutorial) {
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
            _TrayKitCard(
              assetPath: CableType.straightThrough.assetPath,
              label: 'Straight-Through',
              stockText: 'x${c.practiceCables}',
              available: c.practiceCables > 0,
              selected: _mode == _WorkbenchMode.connect &&
                  _selectedCable == CableType.straightThrough,
              onTap: () {
                setState(() => _selectedCable = CableType.straightThrough);
                _setMode(_WorkbenchMode.connect);
              },
            ),
            const Expanded(
              child: Text(
                'Use the task checklist, then select VERIFY PRACTICE.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: HudPalette.cyan,
                  fontSize: 8,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }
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
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TrayCategoryTab(
                    label: 'CABLES',
                    active: _trayTab == _WorkbenchTrayTab.cables,
                    onTap: () =>
                        setState(() => _trayTab = _WorkbenchTrayTab.cables),
                  ),
                  const SizedBox(width: 5),
                  _TrayCategoryTab(
                    label: 'HARDWARE',
                    active: _trayTab == _WorkbenchTrayTab.hardware,
                    onTap: () =>
                        setState(() => _trayTab = _WorkbenchTrayTab.hardware),
                  ),
                ],
              ),
              const Text(
                'FIELD KIT INVENTORY',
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
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _trayTab == _WorkbenchTrayTab.cables
                  ? [
                      _TrayKitCard(
                        assetPath: CableType.straightThrough.assetPath,
                        label: 'Straight-Through',
                        stockText: 'x${c.straightCables}',
                        available: c.straightCables > 0,
                        selected: _mode == _WorkbenchMode.connect &&
                            _selectedCable == CableType.straightThrough,
                        onTap: () {
                          if (c.straightCables <= 0) {
                            setState(() {
                              _statusBanner =
                                  'Out of Straight-Through cables. Restock at BSIT supply cabinets.';
                            });
                            return;
                          }
                          setState(
                            () => _selectedCable = CableType.straightThrough,
                          );
                          _setMode(_WorkbenchMode.connect);
                        },
                      ),
                      _TrayKitCard(
                        assetPath: CableType.crossOver.assetPath,
                        label: 'Cross-Over',
                        stockText: 'x${c.crossCables}',
                        available: c.crossCables > 0,
                        selected: _mode == _WorkbenchMode.connect &&
                            _selectedCable == CableType.crossOver,
                        onTap: () {
                          if (c.crossCables <= 0) {
                            setState(() {
                              _statusBanner =
                                  'Out of Cross-Over cables. Restock at BSIT supply cabinets.';
                            });
                            return;
                          }
                          setState(() => _selectedCable = CableType.crossOver);
                          _setMode(_WorkbenchMode.connect);
                        },
                      ),
                      _TrayKitCard(
                        assetPath: CableType.console.assetPath,
                        label: 'Console',
                        stockText: c.hasConsoleCable ? 'OK' : '0',
                        available: c.hasConsoleCable,
                        selected: _mode == _WorkbenchMode.connect &&
                            _selectedCable == CableType.console,
                        onTap: () {
                          if (!c.hasConsoleCable) {
                            setState(() {
                              _statusBanner =
                                  'No Console cord in kit. Restock at BSIT supply cabinets.';
                            });
                            return;
                          }
                          setState(() => _selectedCable = CableType.console);
                          _setMode(_WorkbenchMode.connect);
                        },
                      ),
                    ]
                  : [
                      _TrayKitCard(
                        assetPath: DeviceType.router2911.assetPath,
                        label: 'Spare 2911',
                        stockText: c.btledRouterId != null
                            ? 'MOUNTED'
                            : (c.hasSpareRouter ? 'x1' : '0'),
                        available:
                            c.hasSpareRouter && c.btledRouterId == null,
                        selected: false,
                        onTap: () {
                          final msg = c.mountSpareBtledRouter();
                          setState(() {
                            _statusBanner = msg;
                            if (c.btledRouterId != null) {
                              _trayTab = _WorkbenchTrayTab.cables;
                            }
                          });
                        },
                      ),
                      Container(
                        margin: const EdgeInsets.only(left: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141C2E),
                          border: Border.all(
                            color: const Color(0xFF2B3550),
                            width: 1.5,
                          ),
                        ),
                        child: const Center(
                          child: Text(
                            'RESTOCK PARTS AT BSIT SUPPLY CABINETS',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: HudPalette.textMuted,
                              fontSize: 8,
                            ),
                          ),
                        ),
                      ),
                    ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarIconButton extends StatelessWidget {
  const _ToolbarIconButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    this.icon,
    this.iconAsset,
    this.badgeText,
    this.active = false,
    this.danger = false,
    this.accentColor,
  });

  final String tooltip;
  final VoidCallback onTap;
  final IconData? icon;
  final String? iconAsset;
  final String? badgeText;
  final bool active;
  final bool danger;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final Color borderColor = active
        ? (danger ? const Color(0xFFEF4444) : HudPalette.amber)
        : (accentColor ?? const Color(0xFF546082));
    final Color fillColor = active
        ? (danger ? const Color(0xFF450A0A) : const Color(0xFF1E293B))
        : const Color(0xFF141C2E);
    final Color fg = active
        ? Colors.white
        : (accentColor ?? const Color(0xFFCBD5E1));

    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 220),
      child: GamePressable(
        onTap: onTap,
        child: Container(
          height: 28,
          constraints: const BoxConstraints(minWidth: 28),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: borderColor, width: 1.3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconAsset != null)
                Image.asset(
                  iconAsset!,
                  width: 14,
                  height: 14,
                  filterQuality: FilterQuality.none,
                )
              else if (icon != null)
                Icon(icon, size: 14, color: fg),
              if (badgeText != null) ...[
                const SizedBox(width: 3),
                Text(
                  badgeText!,
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: fg,
                    fontSize: 6.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TrayCategoryTab extends StatelessWidget {
  const _TrayCategoryTab({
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
          color: active ? const Color(0xFF1E293B) : HudPalette.bgSlotMuted,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: active ? HudPalette.amber : HudPalette.borderSlate,
            width: 1.3,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: active ? Colors.white : HudPalette.textMuted,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _TrayKitCard extends StatelessWidget {
  const _TrayKitCard({
    required this.assetPath,
    required this.label,
    required this.stockText,
    required this.available,
    required this.selected,
    required this.onTap,
  });

  final String assetPath;
  final String label;
  final String stockText;
  final bool available;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GamePressable(
        onTap: onTap,
        child: Container(
          width: 112,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF1E293B) : const Color(0xFF141C2E),
            border: Border.all(
              color: selected
                  ? HudPalette.amber
                  : (available
                      ? const Color(0xFF546082)
                      : const Color(0xFF283548)),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Opacity(
                opacity: available ? 1.0 : 0.45,
                child: Image.asset(
                  assetPath,
                  width: 30,
                  height: 30,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: selected
                            ? HudPalette.amber
                            : (available ? Colors.white : HudPalette.textMuted),
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stockText,
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: available
                            ? HudPalette.cyan
                            : const Color(0xFF64748B),
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

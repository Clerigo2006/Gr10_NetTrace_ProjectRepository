import 'package:nettrace_development/services/game_audio_service.dart';
import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

enum FieldLabKind {
  osiStack,
  rj45Crimper,
  binaryDecoder,
  portGatekeeper,
  vlanMacSorter,
  wifiAclInspector,
}

class BeginnerFieldLabSpec {
  const BeginnerFieldLabSpec({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.buildingLabel,
    required this.roomHint,
    required this.targetFolders,
    required this.propNames,
    this.rewardStraight = 0,
    this.rewardCross = 0,
    this.rewardConsole = false,
    required this.rewardLabel,
    required this.conceptTip,
  });

  final String id;
  final FieldLabKind kind;
  final String title;
  final String subtitle;
  final String buildingLabel;
  final String roomHint;
  final Set<String> targetFolders;
  final Set<String> propNames;
  final int rewardStraight;
  final int rewardCross;
  final bool rewardConsole;
  final String rewardLabel;
  final String conceptTip;

  static const List<BeginnerFieldLabSpec> allLabs = [
    BeginnerFieldLabSpec(
      id: 'lab_osi_stack',
      kind: FieldLabKind.osiStack,
      title: 'OSI LAYER BUILDER',
      subtitle: 'Match real hardware and protocols to the 7-layer OSI model.',
      buildingLabel: 'IT Building',
      roomHint: 'IT Model Room / Computer Lab 1 (Desks)',
      targetFolders: {
        'it_model_room',
        'it_computer_lab1',
        'it_help_desk',
        'it_noc_office',
        'it_console_room',
      },
      propNames: {'desk', 'printer'},
      rewardStraight: 2,
      rewardLabel: '+2 Straight-Through Cables',
      conceptTip:
          'Layer 1 sends electrical bits, Layer 2 frames use MAC addresses, Layer 3 packets use IP addresses, and Layer 4 ports reach applications.',
    ),
    BeginnerFieldLabSpec(
      id: 'lab_rj45_crimper',
      kind: FieldLabKind.rj45Crimper,
      title: 'T568B CABLE CRIMPER',
      subtitle: 'Arrange the 8 UTP wires in T568B pinout order and pick cables.',
      buildingLabel: 'BFPT Building',
      roomHint: 'BFPT Cold Entrance / Packaging Lab (Steel Tables)',
      targetFolders: {
        'bfpt_cold_entrance',
        'bfpt_packaging_lab',
        'bfpt_processing_floor',
        'bfpt_sensor_control',
        'bfpt_repair_workshop',
        'bfpt_qc_lab',
      },
      propNames: {'steel_table', 'sealer'},
      rewardStraight: 2,
      rewardCross: 1,
      rewardLabel: '+2 Straight-Through, +1 Cross-Over',
      conceptTip:
          'T568B places Orange on pins 1-2, Green on pins 3 & 6, Blue on 4-5, and Brown on 7-8.',
    ),
    BeginnerFieldLabSpec(
      id: 'lab_binary_subnet',
      kind: FieldLabKind.binaryDecoder,
      title: '8-BIT BINARY DECODER',
      subtitle: 'Flip bit switches (128 down to 1) to build IPv4 octets.',
      buildingLabel: 'BTLED Building',
      roomHint: 'BTLED Math Lab / Teaching Lab (Desks)',
      targetFolders: {
        'btled_math_lab',
        'btled_teaching_lab',
        'btled_router_workshop',
      },
      propNames: {'desk', 'steel_table'},
      rewardStraight: 1,
      rewardConsole: true,
      rewardLabel: '+1 Straight-Through & Console Cable',
      conceptTip:
          'Each IPv4 octet has 8 bits: 128, 64, 32, 16, 8, 4, 2, 1. Add the active bit values to get the decimal number.',
    ),
    BeginnerFieldLabSpec(
      id: 'lab_port_gatekeeper',
      kind: FieldLabKind.portGatekeeper,
      title: 'PORT & SERVICE MATCHER',
      subtitle: 'Route HTTP, HTTPS, DNS, DHCP, and SSH requests to their ports.',
      buildingLabel: 'BTLED Building',
      roomHint: 'BTLED Transport / Services Lab (Printers & Desks)',
      targetFolders: {
        'btled_transport_room',
        'btled_services_lab',
        'btled_security_lab',
      },
      propNames: {'desk', 'printer'},
      rewardStraight: 2,
      rewardLabel: '+2 Straight-Through Cables',
      conceptTip:
          'Well-known ports identify services: 22 for SSH, 53 for DNS, 67/68 for DHCP, 80 for HTTP, and 443 for HTTPS.',
    ),
    BeginnerFieldLabSpec(
      id: 'lab_vlan_mac_sorter',
      kind: FieldLabKind.vlanMacSorter,
      title: 'VLAN & ROGUE PORT SORTER',
      subtitle: 'Direct Faculty and Student frames and block rogue MAC traffic.',
      buildingLabel: 'Registrar Building',
      roomHint: 'Registrar Hall / Front Counter / Records',
      targetFolders: {
        'reg_front_counter',
        'reg_enrollment_hall',
        'reg_records_room',
        'reg_archive_room',
        'reg_server_room',
        'reg_wiring_closet',
      },
      propNames: {'armchair', 'printer', 'water'},
      rewardStraight: 1,
      rewardCross: 1,
      rewardLabel: '+1 Straight-Through, +1 Cross-Over',
      conceptTip:
          'VLANs separate department traffic on the same switch, while Port Security shuts down unauthorized MAC addresses.',
    ),
    BeginnerFieldLabSpec(
      id: 'lab_wifi_firewall',
      kind: FieldLabKind.wifiAclInspector,
      title: 'WI-FI & TRAFFIC INSPECTOR',
      subtitle: 'Pick a clear 2.4 GHz Wi-Fi channel and filter unsafe packets.',
      buildingLabel: 'Admin & Instructor',
      roomHint: 'Admin Conference / Security Ops / Defense Room',
      targetFolders: {
        'admin_conference_room',
        'admin_security_office',
        'admin_reyes_office',
        'admin_accounting_office',
        'instr_defense_room',
        'instr_design_studio',
        'instr_security_ops',
        'instr_case_lab_a',
        'instr_case_lab_b',
        'instr_case_lab_c',
      },
      propNames: {'screen', 'panel_table', 'cctv_desk', 'table', 'desk', 'printer'},
      rewardStraight: 2,
      rewardCross: 1,
      rewardLabel: '+2 Straight-Through, +1 Cross-Over',
      conceptTip:
          'Channels 1, 6, and 11 do not overlap in 2.4 GHz Wi-Fi, and ACL rules block insecure services like Telnet.',
    ),
  ];

  static const Map<String, String> _idAliases = {
    'lab_t568b': 'lab_rj45_crimper',
    'lab_port_matcher': 'lab_port_gatekeeper',
    'lab_wifi_acl': 'lab_wifi_firewall',
  };

  static BeginnerFieldLabSpec? byId(String id) {
    final canonical = _idAliases[id] ?? id;
    for (final lab in allLabs) {
      if (lab.id == canonical) return lab;
    }
    return null;
  }

  static BeginnerFieldLabSpec? forRoomAndProp(
    String mapFolder,
    String propName,
  ) {
    final normalizedFolder = mapFolder.split('/').last;
    for (final lab in allLabs) {
      if (lab.targetFolders.contains(normalizedFolder) &&
          lab.propNames.contains(propName)) {
        return lab;
      }
    }
    return null;
  }
}

/// Opens an interactive beginner-friendly field lab mini-game.
/// Returns `true` when the player finishes the lab.
Future<bool?> showBeginnerFieldLabModal({
  required BuildContext context,
  required OroquietaCampaignController controller,
  required BeginnerFieldLabSpec lab,
}) {
  return showGameDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _BeginnerFieldLabDialog(
      controller: controller,
      lab: lab,
    ),
  );
}

class _BeginnerFieldLabDialog extends StatefulWidget {
  const _BeginnerFieldLabDialog({
    required this.controller,
    required this.lab,
  });

  final OroquietaCampaignController controller;
  final BeginnerFieldLabSpec lab;

  @override
  State<_BeginnerFieldLabDialog> createState() =>
      _BeginnerFieldLabDialogState();
}

class _BeginnerFieldLabDialogState extends State<_BeginnerFieldLabDialog> {
  bool _completedNow = false;
  String? _rewardMessage;

  void _finishLab() {
    if (_completedNow) {
      Navigator.of(context).pop(true);
      return;
    }
    GameSfx.task.play();
    final alreadyDone =
        widget.controller.completedFieldLabs.contains(widget.lab.id);
    final msg = widget.controller.completeFieldLab(widget.lab);
    setState(() {
      _completedNow = true;
      _rewardMessage =
          alreadyDone ? 'LAB PRACTICE COMPLETE. REVIEW SAVED.' : msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.of(context).size;
    final lab = widget.lab;
    final bool alreadyDone =
        widget.controller.completedFieldLabs.contains(lab.id);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 660,
          maxHeight: (screen.height - 20).clamp(280.0, 480.0),
        ),
        child: CustomPaint(
          painter: const PixelChamferPainter(
            fillColor: Color(0xF00B1220),
            borderColor: Color(0xFF38BDF8),
            notchSize: 5,
            borderWidth: 1.5,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF17243B),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: alreadyDone
                              ? const Color(0xFF34D399)
                              : const Color(0xFFF3A833),
                          width: 1.3,
                        ),
                      ),
                      child: Text(
                        alreadyDone ? 'DONE' : 'FIELD LAB',
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: alreadyDone
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFFF3A833),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lab.title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    GamePressable(
                      key: const Key('field_lab_close_btn'),
                      onTap: () => Navigator.of(context).pop(_completedNow),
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
                const SizedBox(height: 6),
                Text(
                  lab.subtitle,
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 8),
                Container(height: 2, color: const Color(0xFF24344D)),
                const SizedBox(height: 8),
                Expanded(
                  child: _completedNow
                      ? _buildCompleteView(lab)
                      : _buildMiniGameBody(lab.kind),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompleteView(BeginnerFieldLabSpec lab) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(9)),
              color: const Color(0xFF102A22),
              border: Border.all(color: const Color(0xFF22C55E), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LAB PASSED',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Color(0xFF4ADE80),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _rewardMessage ?? lab.rewardLabel,
                  style: const TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Color(0xFFF3A833),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  lab.conceptTip,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: GamePressable(
              key: const Key('field_lab_done_btn'),
              onTap: () => Navigator.of(context).pop(true),
              child: const PixelHudPanel(
                fillColor: Color(0xFF17253D),
                borderColor: HudPalette.cyan,
                notchSize: 3,
                borderWidth: 1.5,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'BACK TO CAMPUS',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniGameBody(FieldLabKind kind) {
    switch (kind) {
      case FieldLabKind.osiStack:
        return _OsiStackLabGame(onComplete: _finishLab);
      case FieldLabKind.rj45Crimper:
        return _Rj45CrimperLabGame(onComplete: _finishLab);
      case FieldLabKind.binaryDecoder:
        return _BinaryDecoderLabGame(onComplete: _finishLab);
      case FieldLabKind.portGatekeeper:
        return _PortGatekeeperLabGame(onComplete: _finishLab);
      case FieldLabKind.vlanMacSorter:
        return _VlanMacSorterLabGame(onComplete: _finishLab);
      case FieldLabKind.wifiAclInspector:
        return _WifiAclLabGame(onComplete: _finishLab);
    }
  }
}

// ---------------------------------------------------------------------------
// 1. OSI Layer Builder
// ---------------------------------------------------------------------------
class _OsiStackLabGame extends StatefulWidget {
  const _OsiStackLabGame({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_OsiStackLabGame> createState() => _OsiStackLabGameState();
}

class _OsiStackLabGameState extends State<_OsiStackLabGame> {
  static const _cards = [
    (item: 'RJ45 UTP Cable & Signals', layer: 'L1 Physical'),
    (item: 'Switch & MAC Address', layer: 'L2 Data Link'),
    (item: 'Router & IP Address', layer: 'L3 Network'),
    (item: 'Web Browser & TCP Port', layer: 'L4/7 Transport & App'),
  ];

  static const _layers = [
    'L1 Physical',
    'L2 Data Link',
    'L3 Network',
    'L4/7 Transport & App',
  ];

  int _index = 0;
  int _round = 1; // 1 = match items, 2 = encapsulation PDU order
  String? _feedback;

  void _pickLayer(String chosen) {
    final target = _cards[_index];
    if (chosen == target.layer) {
      GameSfx.correct.play();
      setState(() {
        _feedback = null;
        if (_index + 1 < _cards.length) {
          _index++;
        } else {
          _round = 2;
        }
      });
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try another answer.';
      });
    }
  }

  void _pickEncapsulation(String choice) {
    if (choice == 'Packet') {
      widget.onComplete();
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try another answer.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_round == 2) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LabBanner(
              stepLabel: 'ROUND 2/2: ENCAPSULATION ORDER',
              prompt:
                  'Fill the missing middle step as data moves down the OSI stack:',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: const [
                _StaticTag('1. Data'),
                _StaticTag('2. Segment'),
                _StaticTag('3. ???', highlight: true),
                _StaticTag('4. Frame'),
                _StaticTag('5. Bits'),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Packet', 'Socket', 'Signal'].map((opt) {
                return _OptionButton(
                  label: opt,
                  onTap: () => _pickEncapsulation(opt),
                );
              }).toList(),
            ),
            if (_feedback != null) _FeedbackBox(_feedback!),
          ],
        ),
      );
    }

    final current = _cards[_index];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabBanner(
            stepLabel: 'ROUND 1/2: MATCH ${_index + 1}/${_cards.length}',
            prompt: 'Tap the OSI layer that handles: ${current.item}',
          ),
          const SizedBox(height: 10),
          ..._layers.map((layer) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: _OptionButton(
                label: layer,
                onTap: () => _pickLayer(layer),
              ),
            );
          }),
          if (_feedback != null) _FeedbackBox(_feedback!),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. T568B Cable Crimper
// ---------------------------------------------------------------------------
class _Rj45CrimperLabGame extends StatefulWidget {
  const _Rj45CrimperLabGame({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_Rj45CrimperLabGame> createState() => _Rj45CrimperLabGameState();
}

class _Rj45CrimperLabGameState extends State<_Rj45CrimperLabGame> {
  static const _t568bOrder = [
    (label: 'W-O', name: 'White-Orange', color: Color(0xFFFDBA74)),
    (label: 'O', name: 'Orange', color: Color(0xFFF97316)),
    (label: 'W-G', name: 'White-Green', color: Color(0xFF86EFAC)),
    (label: 'BL', name: 'Blue', color: Color(0xFF3B82F6)),
    (label: 'W-BL', name: 'White-Blue', color: Color(0xFF93C5FD)),
    (label: 'G', name: 'Green', color: Color(0xFF22C55E)),
    (label: 'W-BR', name: 'White-Brown', color: Color(0xFFD6B48A)),
    (label: 'BR', name: 'Brown', color: Color(0xFF92400E)),
  ];

  final List<int> _pickedIndices = [];
  int _round = 1;
  int _cableQuizIdx = 0;
  String? _feedback;

  static const _cableQuestions = [
    (
      prompt: 'Connect a Student PC to a Classroom Switch:',
      answer: 'Straight-Through',
    ),
    (
      prompt: 'Connect a Laptop serial port to a Switch Console port:',
      answer: 'Console',
    ),
  ];

  void _tapWire(int idx) {
    if (_pickedIndices.contains(idx)) return;
    final expectedIdx = _pickedIndices.length;
    if (idx == expectedIdx) {
      GameSfx.correct.play();
      setState(() {
        _pickedIndices.add(idx);
        _feedback = null;
      });
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try a different wire for pin ${expectedIdx + 1}.';
      });
    }
  }

  void _pickCable(String choice) {
    final q = _cableQuestions[_cableQuizIdx];
    if (choice == q.answer) {
      setState(() {
        _feedback = null;
        if (_cableQuizIdx + 1 < _cableQuestions.length) {
          GameSfx.correct.play();
          _cableQuizIdx++;
        } else {
          widget.onComplete();
        }
      });
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try another answer.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_round == 2) {
      final q = _cableQuestions[_cableQuizIdx];
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LabBanner(
              stepLabel:
                  'ROUND 2/2: CABLE PICKER (${_cableQuizIdx + 1}/${_cableQuestions.length})',
              prompt: q.prompt,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Straight-Through', 'Cross-Over', 'Console'].map((c) {
                return _OptionButton(
                  label: c,
                  onTap: () => _pickCable(c),
                );
              }).toList(),
            ),
            if (_feedback != null) _FeedbackBox(_feedback!),
          ],
        ),
      );
    }

    final bool allPinned = _pickedIndices.length == _t568bOrder.length;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _LabBanner(
            stepLabel: 'ROUND 1/2: T568B PINOUT (PINS 1 TO 8)',
            prompt: 'Tap each wire in T568B order to load the RJ45 plug.',
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF070D18),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: const Color(0xFF3B4D6B), width: 1.3),
            ),
            child: Column(
              children: [
                const Text(
                  'RJ-45 CRYSTAL PLUG · GOLD PINS 1 TO 8',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Color(0xFF94A3B8),
                    fontSize: 7.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: List.generate(8, (pin) {
                    final filled = pin < _pickedIndices.length;
                    final wire =
                        filled ? _t568bOrder[_pickedIndices[pin]] : null;
                    return Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height: 44,
                        decoration: BoxDecoration(
                          color: wire?.color ?? const Color(0xFF0F182B),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: filled
                                ? Colors.white
                                : const Color(0xFF3B4D6B),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              height: 6,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: filled
                                    ? const Color(0xFFF3A833)
                                    : const Color(0xFF233047),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Text(
                                wire?.label ?? '${pin + 1}',
                                style: TextStyle(
                                  fontFamily: 'Silkscreen',
                                  color: filled
                                      ? Colors.black
                                      : const Color(0xFF94A3B8),
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [3, 0, 6, 1, 4, 7, 2, 5].map((wireIdx) {
              final wire = _t568bOrder[wireIdx];
              final used = _pickedIndices.contains(wireIdx);
              return GamePressable(
                key: Key('crimper_wire_${wire.label}'),
                onTap: used ? null : () => _tapWire(wireIdx),
                child: Opacity(
                  opacity: used ? 0.35 : 1.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(9)),
                      color: const Color(0xFF141C2E),
                      border: Border.all(color: wire.color, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 10, height: 10, color: wire.color),
                        const SizedBox(width: 6),
                        Text(
                          wire.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (_feedback != null) _FeedbackBox(_feedback!),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GamePressFeedback(
                child: TextButton(
                  onPressed: () => setState(() {
                    _pickedIndices.clear();
                    _feedback = null;
                  }),
                  child: const Text(
                    'RESET PINS',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Color(0xFF94A3B8),
                      fontSize: 9,
                    ),
                  ),
                ),
              ),
              if (allPinned)
                GamePressable(
                  key: const Key('crimper_crimp_btn'),
                  onTap: () => setState(() {
                    _round = 2;
                    _feedback = null;
                  }),
                  child: const PixelHudPanel(
                    fillColor: Color(0xFF102A22),
                    borderColor: Color(0xFF22C55E),
                    notchSize: 3,
                    borderWidth: 1.5,
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text(
                      'CRIMP PLUG -> NEXT',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Color(0xFF4ADE80),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. 8-Bit Binary Decoder
// ---------------------------------------------------------------------------
class _BinaryDecoderLabGame extends StatefulWidget {
  const _BinaryDecoderLabGame({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_BinaryDecoderLabGame> createState() => _BinaryDecoderLabGameState();
}

class _BinaryDecoderLabGameState extends State<_BinaryDecoderLabGame> {
  static const _weights = [128, 64, 32, 16, 8, 4, 2, 1];
  static const _targets = [192, 168];

  final List<bool> _bits = List<bool>.filled(8, false);
  int _round = 0; // 0 -> 192, 1 -> 168, 2 -> broadcast question
  String? _feedback;

  int get _currentSum {
    int sum = 0;
    for (int i = 0; i < 8; i++) {
      if (_bits[i]) sum += _weights[i];
    }
    return sum;
  }

  void _checkOctet() {
    final target = _targets[_round];
    if (_currentSum == target) {
      GameSfx.correct.play();
      setState(() {
        _feedback = null;
        for (int i = 0; i < 8; i++) {
          _bits[i] = false;
        }
        _round++;
      });
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback =
            'Current total is $_currentSum. Toggle switches until the sum equals $target.';
      });
    }
  }

  void _pickBroadcast(String addr) {
    if (addr == '192.168.1.255') {
      widget.onComplete();
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try another answer.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_round >= 2) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _LabBanner(
              stepLabel: 'ROUND 3/3: NETWORK VS BROADCAST',
              prompt:
                  'Tap the Broadcast address for the 192.168.1.0/24 subnet:',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['192.168.1.0', '192.168.1.1', '192.168.1.255']
                  .map((addr) {
                return _OptionButton(
                  label: addr,
                  onTap: () => _pickBroadcast(addr),
                );
              }).toList(),
            ),
            if (_feedback != null) _FeedbackBox(_feedback!),
          ],
        ),
      );
    }

    final target = _targets[_round];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabBanner(
            stepLabel: 'ROUND ${_round + 1}/3: BUILD OCTET $target',
            prompt: 'Toggle the 8 bit switches so their total equals $target.',
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(8, (i) {
              final on = _bits[i];
              return Expanded(
                child: GamePressable(
                  key: Key('binary_bit_${_weights[i]}'),
                  onTap: () => setState(() => _bits[i] = !_bits[i]),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: on
                          ? const Color(0xFF102A22)
                          : const Color(0xFF0F182B),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: on
                            ? const Color(0xFF34D399)
                            : const Color(0xFF3B4D6B),
                        width: 1.4,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${_weights[i]}',
                          style: const TextStyle(
                            fontFamily: 'Silkscreen',
                            color: Color(0xFF94A3B8),
                            fontSize: 7.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          on ? '1' : '0',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: on ? const Color(0xFF4ADE80) : Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SUM: $_currentSum / $target',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: _currentSum == target
                      ? const Color(0xFF4ADE80)
                      : const Color(0xFFF3A833),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              GamePressable(
                key: const Key('binary_check_btn'),
                onTap: _checkOctet,
                child: const PixelHudPanel(
                  fillColor: Color(0xFF17253D),
                  borderColor: HudPalette.cyan,
                  notchSize: 3,
                  borderWidth: 1.5,
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  child: Text(
                    'CHECK OCTET',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_feedback != null) _FeedbackBox(_feedback!),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Service & Port Gatekeeper
// ---------------------------------------------------------------------------
class _PortGatekeeperLabGame extends StatefulWidget {
  const _PortGatekeeperLabGame({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_PortGatekeeperLabGame> createState() => _PortGatekeeperLabGameState();
}

class _PortGatekeeperLabGameState extends State<_PortGatekeeperLabGame> {
  static const _requests = [
    (prompt: 'Load campus web portal over HTTPS', port: '443'),
    (prompt: 'Lease an automatic IPv4 address via DHCP', port: '67 / 68'),
    (prompt: 'Resolve nettrace.lab domain name via DNS', port: '53'),
    (prompt: 'Open encrypted remote CLI via SSH', port: '22'),
  ];

  int _step = 0;
  String? _feedback;

  void _pickPort(String port) {
    final target = _requests[_step];
    if (port == target.port) {
      setState(() {
        _feedback = null;
        if (_step + 1 < _requests.length) {
          GameSfx.correct.play();
          _step++;
        } else {
          widget.onComplete();
        }
      });
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try another answer.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _requests[_step];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabBanner(
            stepLabel: 'PACKET ${_step + 1}/${_requests.length}',
            prompt: current.prompt,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF070D18),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFF233047), width: 1.2),
            ),
            child: Row(
              children: [
                const Icon(Icons.security, color: Color(0xFF38BDF8), size: 15),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'FIREWALL INSPECTOR · SRC: 192.168.10.25 -> DST PORT: ???',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      color: Color(0xFF38BDF8),
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['22', '53', '67 / 68', '80', '443'].map((port) {
              return _OptionButton(
                label: 'PORT $port',
                onTap: () => _pickPort(port),
              );
            }).toList(),
          ),
          if (_feedback != null) _FeedbackBox(_feedback!),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Switch VLAN & Rogue Port Sorter
// ---------------------------------------------------------------------------
class _VlanMacSorterLabGame extends StatefulWidget {
  const _VlanMacSorterLabGame({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_VlanMacSorterLabGame> createState() => _VlanMacSorterLabGameState();
}

class _VlanMacSorterLabGameState extends State<_VlanMacSorterLabGame> {
  static const _frames = [
    (label: 'Faculty Laptop (Staff Records)', lane: 'VLAN 10 (Staff)'),
    (label: 'Enrollment Kiosk (Student Queue)', lane: 'VLAN 20 (Students)'),
    (label: 'Registrar Receipt Printer', lane: 'VLAN 10 (Staff)'),
    (
      label: 'Unknown MAC 000c.2999.bad1 on Fa0/8',
      lane: 'BLOCK (Port Security)'
    ),
  ];

  int _step = 0;
  String? _feedback;

  void _pickLane(String lane) {
    final current = _frames[_step];
    if (lane == current.lane) {
      setState(() {
        _feedback = null;
        if (_step + 1 < _frames.length) {
          GameSfx.correct.play();
          _step++;
        } else {
          widget.onComplete();
        }
      });
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try another answer.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _frames[_step];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabBanner(
            stepLabel: 'FRAME ${_step + 1}/${_frames.length}',
            prompt: 'Assign incoming frame: ${current.label}',
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF070D18),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFF233047), width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'SW-2960 PORTS:',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Color(0xFF94A3B8),
                    fontSize: 7.5,
                  ),
                ),
                Row(
                  children: List.generate(8, (p) {
                    final activePort = (_step == 3 && p == 7) || (_step < 3 && p == _step);
                    final isRogue = _step == 3 && p == 7;
                    return Container(
                      width: 14,
                      height: 12,
                      margin: const EdgeInsets.only(left: 3),
                      decoration: BoxDecoration(
                        color: activePort
                            ? (isRogue
                                ? const Color(0xFFF87171)
                                : const Color(0xFF34D399))
                            : const Color(0xFF17243B),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: const Color(0xFF3B4D6B),
                          width: 1,
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ...['VLAN 10 (Staff)', 'VLAN 20 (Students)', 'BLOCK (Port Security)']
              .map((lane) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: _OptionButton(
                label: lane,
                onTap: () => _pickLane(lane),
              ),
            );
          }),
          if (_feedback != null) _FeedbackBox(_feedback!),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Wi-Fi Channel & ACL Traffic Inspector
// ---------------------------------------------------------------------------
class _WifiAclLabGame extends StatefulWidget {
  const _WifiAclLabGame({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_WifiAclLabGame> createState() => _WifiAclLabGameState();
}

class _WifiAclLabGameState extends State<_WifiAclLabGame> {
  int _stage = 0; // 0 = Wi-Fi channel, 1..3 = ACL rules
  String? _feedback;

  static const _aclChecks = [
    (
      packet: 'Student Laptop -> Campus Web Server (HTTPS 443)',
      action: 'ALLOW',
    ),
    (
      packet: 'Unknown Host -> Core Switch (Unencrypted Telnet 23)',
      action: 'DENY',
    ),
    (
      packet: 'Instructor PC -> Local DNS Server (Port 53)',
      action: 'ALLOW',
    ),
  ];

  void _pickChannel(String ch) {
    if (ch == 'Channel 11') {
      GameSfx.correct.play();
      setState(() {
        _feedback = null;
        _stage = 1;
      });
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try another answer.';
      });
    }
  }

  void _pickAcl(String action) {
    final rule = _aclChecks[_stage - 1];
    if (action == rule.action) {
      setState(() {
        _feedback = null;
        if (_stage < _aclChecks.length) {
          GameSfx.correct.play();
          _stage++;
        } else {
          widget.onComplete();
        }
      });
    } else {
      GameSfx.retry.play();
      setState(() {
        _feedback = 'Try another answer.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == 0) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _LabBanner(
              stepLabel: 'PART 1/2: 2.4 GHZ WI-FI CHANNEL',
              prompt:
                  'Nearby APs use Channel 1 and Channel 6. Pick the clear non-overlapping channel:',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: const ['Channel 1', 'Channel 3', 'Channel 6', 'Channel 11'].map((channel) {
                return _OptionButton(
                  label: channel,
                  onTap: () => _pickChannel(channel),
                );
              }).toList(),
            ),
            if (_feedback != null) _FeedbackBox(_feedback!),
          ],
        ),
      );
    }

    final rule = _aclChecks[_stage - 1];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabBanner(
            stepLabel: 'PART 2/2: FIREWALL RULE $_stage/${_aclChecks.length}',
            prompt: rule.packet,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _OptionButton(
                  label: 'ALLOW',
                  onTap: () => _pickAcl('ALLOW'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _OptionButton(
                  label: 'DENY',
                  onTap: () => _pickAcl('DENY'),
                ),
              ),
            ],
          ),
          if (_feedback != null) _FeedbackBox(_feedback!),
        ],
      ),
    );
  }
}

class _LabBanner extends StatelessWidget {
  const _LabBanner({required this.stepLabel, required this.prompt});
  final String stepLabel;
  final String prompt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF0F182B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF233047), width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            stepLabel,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF38BDF8),
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            prompt,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFF17243B),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFF3A833), width: 1.3),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Silkscreen',
            color: Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _StaticTag extends StatelessWidget {
  const _StaticTag(this.label, {this.highlight = false});
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFF17243B) : const Color(0xFF070D18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight ? const Color(0xFF38BDF8) : const Color(0xFF233047),
          width: 1.3,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Silkscreen',
          color: highlight ? const Color(0xFF38BDF8) : Colors.white,
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FeedbackBox extends StatelessWidget {
  const _FeedbackBox(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1810),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFF3A833), width: 1.3),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Color(0xFFFDE68A),
          fontSize: 11.5,
        ),
      ),
    );
  }
}

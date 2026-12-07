import 'dart:convert';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/campaign_cutscene_modal.dart';
import 'package:nettrace_development/campaign/campaign_modals.dart';
import 'package:nettrace_development/campaign/campaign_rack_workbench.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/campaign/isometric_campus_screen.dart';
import 'package:nettrace_development/flame/campus_surroundings.dart';
import 'package:nettrace_development/flame/flame_sprite_registry.dart';
import 'package:nettrace_development/flame/iso_map_component.dart';
import 'package:nettrace_development/flame/oroquieta_flame_game.dart';
import 'package:nettrace_development/flame/world_ambient_fx.dart';
import 'package:nettrace_development/flame/world_lighting_fx.dart';
import 'package:nettrace_development/widget/virtual_thumbstick.dart';
import 'package:nettrace_development/sandbox/ios_cli_engine.dart';
import 'package:nettrace_development/sandbox/network_engine.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/top_bar_modals.dart';

Future<void> _finishOpeningCutscene(WidgetTester tester) async {
  final frames = CampaignStoryData.cutsceneOpening.frames.length;
  for (var frame = 1; frame <= frames; frame++) {
    await tester.tap(find.text(frame == frames ? 'CONTINUE' : 'NEXT'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  test('chapter turn-in automatically saves campaign progress', () {
    final app = NetTraceAppState.instance;
    app
      ..signOut()
      ..setActiveSlot(2);
    final campaign = OroquietaCampaignController();
    addTearDown(campaign.dispose);

    campaign
      ..restockFromPartsShelf()
      ..powerOnBsitServer()
      ..patchBsitLanCables();
    final server = campaign.topology.getDevice(campaign.bsitServerId)!;
    server.primaryNic!
      ..ipAddress = '192.168.10.2'
      ..subnetMask = '255.255.255.0';

    expect(campaign.tryCompleteCurrentChapter(), isNotNull);

    expect(app.saveSlots[1]?.chapterIndex, 1);
    expect(app.saveSlots[1]?.mapFolder, campaign.currentMapFolder);
    expect(app.saveSlots[2], isNull);
  });

  testWidgets('NPC follow-up questions use interaction markers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = OroquietaCampaignController();
    addTearDown(controller.dispose);
    final pages = controller.dialogueForNpc('ping');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showCampaignDialogueModal(context: context, pages: pages),
              child: const Text('Talk'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Talk'));
    await tester.pumpAndSettle();
    for (final marker in ['A.', 'B.', 'C.', 'D.']) {
      expect(find.text(marker), findsNothing);
    }
    expect(find.text('◇'), findsWidgets);
    expect(find.text('◆'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogue_choice_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BACK TO CHOICES'));
    await tester.pumpAndSettle();
    expect(find.text('[OK]'), findsOneWidget);
    expect(find.text('Where should I go next?'), findsOneWidget);
  });

  test('Oroquieta City 12-chapter Networking 1 and 2 campaign completes end to end', () {
    final campaign = OroquietaCampaignController();
    addTearDown(campaign.dispose);
    final topo = campaign.topology;
    final coreR1 = topo.getDevice(campaign.coreRouterId)!;
    final bsitSrv = topo.getDevice(campaign.bsitServerId)!;
    final bsitSw = topo.getDevice(campaign.bsitSwitchId)!;

    // ── CHAPTER 1 (Day 1 IT): Topologies, Cabling & LAN IPv4 ──
    expect(campaign.chapterIndex, 0);
    campaign.restockFromPartsShelf();
    campaign.powerOnBsitServer();
    campaign.patchBsitLanCables();
    bsitSrv.primaryNic!
      ..ipAddress = '192.168.10.2'
      ..subnetMask = '255.255.255.0';
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 1);

    // ── CHAPTER 2 (Day 1 IT): OSI, Default Gateways & Cisco IOS ──
    for (final cmd in ['en', 'conf t', 'banner motd #IT Dept Only#', 'end']) {
      IosCliEngine.executeIos(topo, bsitSw, cmd);
    }
    for (final cmd in [
      'en',
      'conf t',
      'int g0/0',
      'ip address 192.168.10.1 255.255.255.0',
      'no shut',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, coreR1, cmd);
    }
    bsitSrv.defaultGateway = '192.168.10.1';
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 2);

    // ── CHAPTER 3 (Day 2 BFPT): Physical Media & /26 Uplink ──
    campaign.replaceBfptSoakedUplink();
    for (final cmd in [
      'conf t',
      'int g0/2',
      'ip address 192.168.30.1 255.255.255.192',
      'no shut',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, coreR1, cmd);
    }
    final bfptPc = topo.getDevice(campaign.bfptPcId)!;
    IosCliEngine.executeHostPrompt(
      topo,
      bfptPc,
      'ping 192.168.30.1',
      onSuccessfulPing: (targetIp) =>
          campaign.recordSuccessfulPing(bfptPc.id, targetIp),
    );
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 3);

    // ── CHAPTER 4 (Day 2 BFPT): Ethernet, ARP & L1/L2 Sensor Faults ──
    final bfptSensor = topo.getDevice(campaign.bfptSensorPcId)!;
    campaign.unplugCampaignCable(bfptSensor.primaryNic!.connectedLinkId!);
    campaign.restockFromPartsShelf();
    campaign.connectCampaignCable(
      deviceAId: campaign.bfptSensorPcId,
      deviceBId: campaign.bfptSwitchId,
      cableType: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/2',
    );
    topo.fastForwardTime();
    final bfptSw = topo.getDevice(campaign.bfptSwitchId)!;
    for (final cmd in ['en', 'conf t', 'int f0/2', 'no shut', 'end']) {
      IosCliEngine.executeIos(topo, bfptSw, cmd);
    }
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 4);

    // ── CHAPTER 5 (Day 3 BTLED): Subnetting, /30 Routing & IPv6 ──
    campaign.restockFromPartsShelf();
    campaign.replaceBtledBurntRouter();
    for (final cmd in [
      'conf t',
      'int g0/3',
      'ip address 10.0.0.1 255.255.255.252',
      'no shut',
      'exit',
      'ip route 192.168.40.0 255.255.255.0 10.0.0.2',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, coreR1, cmd);
    }
    final btledR2 = topo.getDevice(campaign.btledRouterId!)!;
    for (final cmd in [
      'en',
      'conf t',
      'ipv6 unicast-routing',
      'int g0/0',
      'ip address 10.0.0.2 255.255.255.252',
      'no shut',
      'int g0/1',
      'ip address 192.168.40.1 255.255.255.0',
      'ipv6 address 2001:db8:40::1/64',
      'no shut',
      'exit',
      'ip route 0.0.0.0 0.0.0.0 10.0.0.1',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, btledR2, cmd);
    }
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 5);

    // ── CHAPTER 6 (Day 3 BTLED / Act I Finale): Transport, DNS & SSH ──
    bsitSrv.dnsServiceEnabled = true;
    bsitSrv.dnsRecords.add(
      DnsRecord(domain: 'enroll.oroquieta.edu.ph', ipAddress: '192.168.10.2'),
    );
    for (final cmd in [
      'conf t',
      'enable secret nettrace',
      'crypto key generate rsa',
      'ip ssh version 2',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, btledR2, cmd);
    }
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 6);

    // ── CHAPTER 7 (Day 4 Registrar): Port Security, VLANs & 802.1Q Trunk ──
    campaign.restockFromPartsShelf();
    campaign.patchRegistrarTrunk();
    final regSw = topo.getDevice(campaign.regSwitchId)!;
    for (final cmd in [
      'en',
      'conf t',
      'vlan 10',
      'name STUDENT',
      'vlan 20',
      'name REGISTRAR',
      'int f0/1',
      'switchport mode access',
      'switchport access vlan 20',
      'switchport port-security',
      'switchport port-security maximum 1',
      'switchport port-security mac-address sticky',
      'int f0/2',
      'switchport mode access',
      'switchport access vlan 10',
      'int g0/2',
      'switchport mode trunk',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, regSw, cmd);
    }
    for (final cmd in [
      'en',
      'conf t',
      'int g0/3',
      'switchport mode trunk',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, bsitSw, cmd);
    }
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 7);

    // ── CHAPTER 8 (Day 4 Registrar): Inter-VLAN, Rapid PVST+ & LACP ──
    for (final cmd in [
      'conf t',
      'int g0/1',
      'ip address 192.168.20.1 255.255.255.0',
      'no shut',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, coreR1, cmd);
    }
    for (final cmd in [
      'conf t',
      'spanning-tree mode rapid-pvst',
      'int g0/1',
      'switchport access vlan 20',
      'int g0/2',
      'channel-group 1 mode active',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, regSw, cmd);
    }
    for (final cmd in [
      'conf t',
      'spanning-tree vlan 1 priority 4096',
      'int g0/3',
      'channel-group 1 mode active',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, bsitSw, cmd);
    }
    final regPc = topo.getDevice(campaign.registrarPcId)!;
    regPc.defaultGateway = '192.168.20.1';
    regPc.dnsServer = '192.168.10.2';
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 8);

    // ── CHAPTER 9 (Day 5 Admin): DHCPv4, WLAN & Static Edge Route ──
    for (final cmd in [
      'conf t',
      'ip dhcp pool BFPT',
      'network 192.168.30.0 255.255.255.192',
      'default-router 192.168.30.1',
      'dns-server 192.168.10.2',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, coreR1, cmd);
    }
    topo.requestDhcp(campaign.bfptPcId, silent: true);
    final adminAp = topo.getDevice(campaign.adminApId)!;
    for (final cmd in [
      'en',
      'conf t',
      'wlan SSID OROQUIETA-ADMIN security wpa2',
      'int g0/0',
      'ip address 192.168.50.2 255.255.255.0',
      'no shut',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, adminAp, cmd);
    }
    final adminR3 = topo.getDevice(campaign.adminRouterId)!;
    for (final cmd in [
      'en',
      'conf t',
      'int g0/1',
      'ip address 192.168.50.1 255.255.255.0',
      'no shut',
      'int g0/0',
      'ip address 203.177.12.2 255.255.255.252',
      'no shut',
      'exit',
      'ip route 0.0.0.0 0.0.0.0 203.177.12.1',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, adminR3, cmd);
    }
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 9);

    // ── CHAPTER 10 (Day 5 Admin): OSPF Area 0, ACLs & NAT/PAT ──
    for (final cmd in [
      'conf t',
      'int g0/4',
      'ip address 172.16.0.1 255.255.255.252',
      'no shut',
      'exit',
      'router ospf 1',
      'network 172.16.0.0 0.0.0.3 area 0',
      'network 192.168.10.0 0.0.0.255 area 0',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, coreR1, cmd);
    }
    for (final cmd in [
      'conf t',
      'int g0/2',
      'ip address 172.16.0.2 255.255.255.252',
      'no shut',
      'exit',
      'router ospf 1',
      'network 172.16.0.0 0.0.0.3 area 0',
      'network 192.168.50.0 0.0.0.255 area 0',
      'exit',
      'access-list 1 permit 192.168.50.0 0.0.0.255',
      'int g0/1',
      'ip nat inside',
      'int g0/0',
      'ip nat outside',
      'exit',
      'ip nat inside source list 1 interface g0/0 overload',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, adminR3, cmd);
    }
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 10);

    // ── CHAPTER 11 (Day 6 Instructor): Three Networking 1 Fault Tickets ──
    final caseA = topo.getDevice(campaign.caseAPcId)!;
    campaign.unplugCampaignCable(caseA.primaryNic!.connectedLinkId!);
    campaign.restockFromPartsShelf();
    campaign.connectCampaignCable(
      deviceAId: campaign.caseAPcId,
      deviceBId: campaign.facultySwitchId,
      cableType: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/3',
    );
    topo.fastForwardTime();
    final facPc = topo.getDevice(campaign.facultyPcId)!;
    facPc.primaryNic!
      ..ipAddress = '192.168.22.10'
      ..subnetMask = '255.255.255.0';
    facPc.defaultGateway = '192.168.22.1';
    topo.getDevice(campaign.caseCPcId)!.dnsServer = '192.168.22.2';
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.chapterIndex, 11);

    // ── CHAPTER 12 (Day 6 Instructor): Design Hardening, Rogue-Rig & Final Defense ──
    final facSw = topo.getDevice(campaign.facultySwitchId)!;
    for (final cmd in [
      'en',
      'conf t',
      'int f0/1',
      'switchport port-security',
      'switchport port-security maximum 1',
      'switchport port-security mac-address sticky',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, facSw, cmd);
    }
    for (final cmd in ['en', 'conf t', 'int f0/8', 'shutdown', 'end']) {
      IosCliEngine.executeIos(topo, bsitSw, cmd);
    }
    expect(campaign.tryCompleteCurrentChapter(), isNotNull);
    expect(campaign.isCampaignCompleted, isTrue);
    expect(NetTraceAppState.instance.unlockedLessons.length, 12);

    // Verify restoring from saved slot reconstructs full 12/12 network state
    campaign.saveProgress(1);
    final savedSlot = NetTraceAppState.instance.latestSaveSlot!;
    final restored = OroquietaCampaignController(initialSave: savedSlot);
    addTearDown(restored.dispose);
    expect(restored.isCampaignCompleted, isTrue);
    expect(
      restored.topology
          .tracePacket(
            sourceDeviceId: restored.btledPcId,
            targetIp: '192.168.10.2',
          )
          .success,
      isTrue,
    );
    expect(
      restored.topology
          .tracePacket(
            sourceDeviceId: restored.accountingPcId,
            targetIp: '192.168.10.2',
          )
          .success,
      isTrue,
    );
    expect(
      restored.topology
          .tracePacket(
            sourceDeviceId: restored.facultyPcId,
            targetIp: '192.168.22.2',
          )
          .success,
      isTrue,
    );
  });

  test(
    'Official campus and room maps load, and save slots keep the map folder',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      for (final folder in [
        'campus',
        'rooms/it_server_room',
        'rooms/instr_hall_1f',
      ]) {
        final raw = await rootBundle.loadString(
          'assets/images/$folder/map.json',
        );
        final json = jsonDecode(raw) as Map<String, dynamic>;
        expect(json['doors'], isA<List<dynamic>>(), reason: folder);
      }

      expect(FlameSpriteRegistry.idleStateForDir('N'), IsoCharAnimState.idleN);
      expect(FlameSpriteRegistry.idleStateForDir('S'), IsoCharAnimState.idleS);
      expect(FlameSpriteRegistry.idleStateForDir('E'), IsoCharAnimState.idleE);
      expect(FlameSpriteRegistry.idleStateForDir('W'), IsoCharAnimState.idleW);
      expect(
        FlameSpriteRegistry.idleStateForDir('NE'),
        IsoCharAnimState.idleNE,
      );
      expect(
        FlameSpriteRegistry.idleStateForDir('NW'),
        IsoCharAnimState.idleNW,
      );
      expect(
        FlameSpriteRegistry.idleStateForDir('SE'),
        IsoCharAnimState.idleSE,
      );
      expect(
        FlameSpriteRegistry.idleStateForDir('SW'),
        IsoCharAnimState.idleSW,
      );
      final playerSheetBytes = await rootBundle.load(
        'assets/images/characters/player.png',
      );
      final header = playerSheetBytes.buffer.asByteData();
      expect(header.getUint32(16), 384);
      expect(header.getUint32(20), 576);

      final campusJson = jsonDecode(
        await rootBundle.loadString('assets/images/campus/map.json'),
      ) as Map<String, dynamic>;
      expect(campusJson['grid'], equals([120, 100]));
      expect(campusJson['tilemap'], isA<Map<String, dynamic>>());
      final doorTargets = (campusJson['doors'] as List<dynamic>)
          .map((d) => (d as Map<String, dynamic>)['to'])
          .toList();
      expect(
        doorTargets,
        containsAll([
          'rooms/it_hall_1f',
          'rooms/btled_hall_1f',
          'rooms/bfpt_hall_1f',
          'rooms/instr_hall_1f',
          'rooms/admin_hall_1f',
          'rooms/reg_hall_1f',
        ]),
      );
      expect(doorTargets.where((t) => t == null), isEmpty);

      final hallJson = jsonDecode(
        await rootBundle.loadString('assets/images/rooms/it_hall_1f/map.json'),
      ) as Map<String, dynamic>;
      final hallTargets = (hallJson['doors'] as List<dynamic>)
          .map((d) => (d as Map<String, dynamic>)['to'])
          .toList();
      expect(hallTargets, contains('rooms/it_server_room'));

      final campaign = OroquietaCampaignController();
      addTearDown(campaign.dispose);
      campaign.transitionToMap(
        targetFolder: 'rooms/it_server_room',
        spawnGx: 1.6,
        spawnGy: 1.6,
      );
      campaign.saveProgress(2);
      final slot = NetTraceAppState.instance.latestSaveSlot!;
      expect(slot.mapFolder, 'rooms/it_server_room');

      final restored = OroquietaCampaignController(initialSave: slot);
      addTearDown(restored.dispose);
      expect(restored.currentMapFolder, 'rooms/it_server_room');
      restored.exitToCampus();
      expect(restored.currentMapFolder, 'campus');
      expect(restored.playerCol, 77.5);
      expect(restored.playerRow, 40.0);
    },
  );

  test('Chapter 3 gateway checklist waits for a successful player ping', () {
    final campaign = OroquietaCampaignController();
    addTearDown(campaign.dispose);
    campaign.chapterIndex = 2;
    campaign.straightCables = 1;
    campaign.replaceBfptSoakedUplink();

    final gateway = campaign.topology
        .getDevice(campaign.coreRouterId)!
        .getPort('GigabitEthernet0/2')!;
    gateway
      ..ipAddress = '192.168.30.1'
      ..subnetMask = '255.255.255.192'
      ..adminUp = true;
    campaign.topology.fastForwardTime();

    final pc = campaign.topology.getDevice(campaign.bfptPcId)!;
    expect(
      campaign.topology
          .tracePacket(
            sourceDeviceId: campaign.bfptPcId,
            targetIp: '192.168.30.1',
          )
          .success,
      isTrue,
    );
    expect(campaign.currentChapterSteps().last.completed, isFalse);

    IosCliEngine.executeHostPrompt(
      campaign.topology,
      pc,
      'ping 192.168.30.254',
      onSuccessfulPing: (targetIp) =>
          campaign.recordSuccessfulPing(pc.id, targetIp),
    );
    expect(campaign.bfptGatewayPingVerified, isFalse);

    IosCliEngine.executeHostPrompt(
      campaign.topology,
      pc,
      'ping 192.168.30.1',
      onSuccessfulPing: (targetIp) =>
          campaign.recordSuccessfulPing(pc.id, targetIp),
    );
    expect(campaign.bfptGatewayPingVerified, isTrue);
    expect(campaign.currentChapterSteps().last.completed, isTrue);
  });

  testWidgets(
    'IsometricCampusScreen renders Oroquieta briefing and Field Guide on mobile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(left: 24, right: 20);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: IsometricCampusScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(GameWidget<OroquietaFlameGame>), findsOneWidget);
      expect(
        tester.getSize(find.byType(GameWidget<OroquietaFlameGame>)),
        const Size(800, 400),
      );
      expect(
        tester.getSize(find.byType(CampusAtmosphereShaderOverlay)),
        const Size(800, 400),
      );

      expect(find.textContaining('OPERATION BLACKOUT'), findsOneWidget);
      expect(find.text('SKIP'), findsNothing);
      await _finishOpeningCutscene(tester);
      await tester.pumpAndSettle();

      final backdrop = find.byKey(const Key('dialogue_scene_backdrop'));
      expect(tester.getSize(backdrop), const Size(800, 400));
      final backdropImage = tester.widget<Image>(backdrop).image as AssetImage;
      expect(
        backdropImage.assetName,
        'assets/images/cutscenes/white_room_boot.png',
      );
      expect(find.byKey(const Key('hud_menu_btn')), findsNothing);
      expect(find.byKey(const Key('hud_objective_pill')), findsNothing);

      final bubble = tester.getRect(
        find.byKey(const Key('dialogue_bubble_tap_area')),
      );
      final enter = tester.getRect(find.byKey(const Key('dialogue_choice_0')));
      final skip = tester.getRect(find.byKey(const Key('dialogue_choice_1')));
      expect(enter.left, closeTo(bubble.left, 0.5));
      expect(skip.width, closeTo(bubble.width, 0.5));
      expect(enter.top, greaterThan(bubble.bottom));
      expect(skip.top, greaterThan(enter.bottom));

      expect(find.text('Enter Tutorial'), findsOneWidget);
      expect(find.text('Skip Tutorial'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Enter Tutorial'), findsOneWidget);

      await tester.tap(find.text('Enter Tutorial'));
      await tester.pump();
      final game = tester
          .widget<GameWidget<OroquietaFlameGame>>(
            find.byType(GameWidget<OroquietaFlameGame>),
          )
          .game!;
      expect(game.inputLocked, isTrue);
      await tester.pump(const Duration(milliseconds: 200));

      // White Room tutorial HUD: step banner and no SKIP button
      expect(find.text('STEP 1/7 · MOVE'), findsOneWidget);
      expect(game.inputLocked, isFalse);
      expect(backdrop, findsNothing);
      expect(find.byKey(const Key('hud_skip_tutorial_btn')), findsNothing);
      expect(find.text('SKIP'), findsNothing);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
      expect(game.keyInput.y, lessThan(0));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
      expect(game.keyInput.length, 0);

      // Top-left objective box is removed on campus; no idle ACT/STR buttons
      expect(find.byKey(const Key('hud_quest_objective')), findsNothing);
      expect(find.byKey(const Key('hud_quest_toggle')), findsNothing);
      expect(find.text('ACT'), findsNothing);
      expect(find.text('STR'), findsNothing);

      // Open Field Kit drawer and tap STR slot tooltip
      await tester.tap(find.byKey(const Key('hud_kit_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('STR'), findsOneWidget);
      await tester.tap(find.text('STR'));
      await tester.pump();
      expect(find.textContaining('Straight-Through UTP'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('WHITE ROOM TUTORIAL'), findsNothing);
      expect(find.text('STORY BRIEF'), findsOneWidget);
      expect(find.text('SAVE GAME'), findsOneWidget);
      expect(find.text('MAIN MENU'), findsOneWidget);
      await tester.tap(find.text('RESUME'));
      await tester.pumpAndSettle();
      expect(find.text('MAIN MENU'), findsNothing);

      await tester.tap(find.byKey(const Key('hud_field_guide_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('PING (CAMPUS CAT)'), findsOneWidget);
      expect(find.textContaining('Walk to the blue marker'), findsWidgets);
    },
  );

  testWidgets('Skipping the tutorial starts the Main Gate welcome', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(540, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: IsometricCampusScreen()));
    final game = tester
        .widget<GameWidget<OroquietaFlameGame>>(
          find.byType(GameWidget<OroquietaFlameGame>),
        )
        .game!;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await _finishOpeningCutscene(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip Tutorial'));
    await tester.pump();
    for (
      var frame = 0;
      frame < 120 && find.text('KUYA GIL').evaluate().isEmpty;
      frame++
    ) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(game.controller.currentMapFolder, 'campus');
    expect(game.controller.gateWelcomeShown, isTrue);
    expect(game.controller.campusTourEnabled, isTrue);
    expect(game.controller.guidedNavigationPrompt, contains('Ping'));
    expect(game.controller.tutorialCompleted, isFalse);
    expect(find.text('KUYA GIL'), findsOneWidget);
    expect(find.text('STEP 1/7 · MOVE'), findsNothing);
  });

  testWidgets(
    'CampaignRackWorkbenchScreen runs Cisco Packet Tracer cabling, power, IP, and verification on mobile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final campaign = OroquietaCampaignController()..restockFromPartsShelf();
      addTearDown(campaign.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: CampaignRackWorkbenchScreen(
            controller: campaign,
            rackId: 'rack_bsit',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Cisco Packet Tracer icon toolbar controls with tooltips and BSIT rack devices
      expect(find.byKey(const Key('workbench_select_btn')), findsOneWidget);
      expect(find.byTooltip('SELECT'), findsOneWidget);
      expect(find.byKey(const Key('workbench_pdu_btn')), findsOneWidget);
      expect(find.byTooltip('PDU PING'), findsOneWidget);
      expect(find.byKey(const Key('workbench_unplug_btn')), findsOneWidget);
      expect(find.byTooltip('UNPLUG'), findsOneWidget);
      expect(find.byKey(const Key('workbench_stp_btn')), findsOneWidget);
      expect(find.byTooltip('+30S STP'), findsOneWidget);
      expect(find.byKey(const Key('workbench_verify_btn')), findsOneWidget);
      expect(find.text('BSIT-Server'), findsOneWidget);
      expect(find.text('BSIT-SW1'), findsOneWidget);
      expect(find.text('BSIT-LabPC'), findsOneWidget);

      // Pick Straight-Through cable and wire BSIT-Server(Fa0) -> BSIT-SW1(Fa0/1)
      await tester.tap(find.text('Straight-Through'));
      await tester.pump();

      await tester.tap(find.text('BSIT-Server'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FastEthernet0'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('BSIT-SW1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FastEthernet0/1'));
      await tester.pumpAndSettle();
      expect(campaign.straightCables, 3);

      // Wire BSIT-LabPC(Fa0) -> BSIT-SW1(Fa0/2)
      await tester.tap(find.text('BSIT-LabPC'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FastEthernet0'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('BSIT-SW1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FastEthernet0/2'));
      await tester.pumpAndSettle();
      expect(campaign.straightCables, 2);

      // Fast-forward switch port convergence and power on BSIT-Server via DeviceInspectorModal
      await tester.tap(find.byKey(const Key('workbench_stp_btn')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('workbench_select_btn')));
      await tester.pump();

      await tester.tap(find.text('BSIT-Server'));
      await tester.pumpAndSettle();
      expect(find.text('PWR: OFF'), findsOneWidget);
      await tester.tap(find.text('PWR: OFF'));
      await tester.pump();
      expect(find.text('PWR: ON'), findsOneWidget);
      await tester.tap(find.text('X'));
      await tester.pumpAndSettle();

      // Assign BSIT-Server IPv4 and verify Chapter 1 completion
      final srv = campaign.topology.getDevice(campaign.bsitServerId)!;
      srv.primaryNic!
        ..ipAddress = '192.168.10.2'
        ..subnetMask = '255.255.255.0';
      campaign.topology.notifyConfigChanged();
      await tester.pump();

      await tester.tap(find.byKey(const Key('workbench_verify_btn')));
      await tester.pumpAndSettle();
      expect(campaign.chapterIndex, 1);

      // Allow switch convergence timers to finish cleanly
      await tester.pump(const Duration(milliseconds: 1500));
    },
  );

  test('White Room tutorial map asset and 36-room campaign story data load cleanly', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final whiteRoomStr = await rootBundle.loadString(
      'assets/images/rooms/tutorial_white_room/map.json',
    );
    final whiteRoomJson = jsonDecode(whiteRoomStr) as Map<String, dynamic>;
    expect(whiteRoomJson['grid'], [14, 12]);
    expect(whiteRoomJson['id'], 'tutorial_white_room');
    expect(whiteRoomJson['endless_floor'], isTrue);
    expect(whiteRoomJson['layers'], isEmpty);
    expect(whiteRoomJson['bounds'], WhiteRoomStep.bounds);

    expect(CampaignStoryData.roomStoryMap.length, 36);
    expect(CampaignStoryData.ghostClues.length, 5);
    expect(CampaignStoryData.campaignGlossary.length, greaterThanOrEqualTo(15));

    final c = OroquietaCampaignController();
    addTearDown(c.dispose);
    c.enterWhiteRoomTutorial();
    expect(c.inWhiteRoom, isTrue);
    expect(c.currentMapFolder, 'rooms/tutorial_white_room');
    expect(c.tutorialStep, WhiteRoomStep.move);
    c.dialogueForNpc('ping');
    c.restockFromPartsShelf();
    c.completeWhiteRoomAndArriveAtGate();
    expect(c.tutorialStep, WhiteRoomStep.move);
    expect(c.practiceCables, 0);
    expect(c.inWhiteRoom, isTrue);

    c.movePlayerStep(0, 4);
    expect(c.playerRow, WhiteRoomStep.start.$2);

    // Walk to cyan target ring -> advance to step 1 (Ping) -> talk to Ping -> step 2
    c.movePlayerStep(0.0, -3.2);
    expect(c.tutorialStep, WhiteRoomStep.meet);
    expect(c.dialogueForNpc('ping').single.text, contains('Supply Cabinet'));
    expect(c.tutorialStep, WhiteRoomStep.supplies);
    c.restockFromPartsShelf();
    expect(c.practiceCables, 2);
    expect(c.tutorialStep, WhiteRoomStep.link);
    expect(c.finishPracticeTask(), isFalse);

    // Complete Practice Lab checks (null return means cable connected cleanly)
    expect(
      c.connectPracticeCable(
        deviceAId: c.practicePcId,
        deviceBId: c.practiceSwitchId,
        cableType: CableType.straightThrough,
        portAName: 'FastEthernet0',
        portBName: 'FastEthernet0/1',
      ),
      isNull,
    );
    c.practiceTopology.fastForwardTime();
    expect(c.finishPracticeTask(), isFalse);
    c.practiceTopology.getDevice(c.practiceServerId)!.poweredOn = true;
    expect(c.finishPracticeTask(), isTrue);
    expect(c.tutorialStep, WhiteRoomStep.address);
    expect(c.finishPracticeTask(), isFalse);
    final practicePc = c.practiceTopology.getDevice(c.practicePcId)!;
    practicePc.primaryNic!
      ..ipAddress = '192.168.1.10'
      ..subnetMask = '255.255.255.0';
    expect(c.finishPracticeTask(), isTrue);
    expect(c.tutorialStep, WhiteRoomStep.test);
    final previousSlot = NetTraceAppState.instance.saveSlots[3];
    addTearDown(() {
      if (previousSlot == null) {
        NetTraceAppState.instance.deleteSaveSlot(3);
      } else {
        NetTraceAppState.instance.writeSaveSlot(previousSlot);
      }
    });
    c.saveProgress(3);
    final checkpoint = CampaignSaveSlot.fromJson(
      NetTraceAppState.instance.saveSlots[3]!.toJson(),
    );
    final restored = OroquietaCampaignController(initialSave: checkpoint);
    addTearDown(restored.dispose);
    expect(restored.tutorialStep, WhiteRoomStep.test);
    expect(restored.playerRow, c.playerRow);
    expect(restored.practiceLinkUp, isTrue);
    expect(restored.practiceServerLinkUp, isTrue);
    expect(restored.practicePcAddressSet, isTrue);
    expect(restored.practiceCables, 1);
    expect(restored.finishPracticeTask(), isFalse);
    final restoredPing = restored.practiceTopology.sendSimplePdu(
      restored.practicePcId,
      restored.practiceServerId,
    );
    restored.recordPracticePdu(
      restored.practicePcId,
      restored.practiceServerId,
      restoredPing,
    );
    expect(restored.finishPracticeTask(), isTrue);
    final reversed = c.practiceTopology.sendSimplePdu(
      c.practiceServerId,
      c.practicePcId,
    );
    c.recordPracticePdu(c.practiceServerId, c.practicePcId, reversed);
    expect(c.finishPracticeTask(), isFalse);
    final result = c.practiceTopology.sendSimplePdu(
      c.practicePcId,
      c.practiceServerId,
    );
    c.recordPracticePdu(c.practicePcId, c.practiceServerId, result);
    expect(c.finishPracticeTask(), isTrue);
    expect(c.tutorialStep, WhiteRoomStep.exit);

    c.completeWhiteRoomAndArriveAtGate();
    expect(c.inWhiteRoom, isFalse);
    expect(c.currentMapFolder, 'campus');
    expect(c.playerCol, 59.5);
    expect(c.playerRow, 94.8);
  });

  testWidgets('Pause menu hides the White Room tutorial option', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const save = CampaignSaveSlot(
      slotId: 1,
      chapterIndex: 0,
      chapterTitle: 'First Light',
      buildingName: 'Help Desk',
      mapFolder: 'rooms/it_help_desk',
      playerCol: 5,
      playerRow: 5,
      hasSpareRouter: false,
      straightCables: 0,
      crossCables: 0,
      hasConsoleCable: false,
      savedAtLabel: '',
      questPhaseName: 'awaitingAccept',
    );
    late final OroquietaFlameGame game;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(home: IsometricCampusScreen(initialSave: save)),
      );
      game = tester
          .widget<GameWidget<OroquietaFlameGame>>(
            find.byType(GameWidget<OroquietaFlameGame>),
          )
          .game!;
      await game.loaded;
    });
    await tester.pump();

    await tester.tap(find.byKey(const Key('hud_menu_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('WHITE ROOM TUTORIAL'), findsNothing);
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(game.controller.currentMapFolder, save.mapFolder);
    expect(find.text('PAUSED'), findsNothing);
  });

  testWidgets('White Room Ping follows and briefs the next task', (
    tester,
  ) async {
    const save = CampaignSaveSlot(
      slotId: 1,
      chapterIndex: 0,
      chapterTitle: 'First Light',
      buildingName: 'White Room',
      mapFolder: WhiteRoomStep.folder,
      playerCol: 7,
      playerRow: 9.4,
      hasSpareRouter: false,
      straightCables: 0,
      crossCables: 0,
      hasConsoleCable: false,
      savedAtLabel: '',
      questPhaseName: 'awaitingAccept',
    );
    const screen = MaterialApp(home: IsometricCampusScreen(initialSave: save));
    final gameWidget = find.byType(GameWidget<OroquietaFlameGame>);
    late final OroquietaFlameGame game;
    await tester.runAsync(() async {
      await tester.pumpWidget(screen);
      game = tester.widget<GameWidget<OroquietaFlameGame>>(gameWidget).game!;
      await game.loaded;
    });
    await tester.pump();

    final c = game.controller;
    final map = game.world.children.whereType<IsoMapComponent>().single;
    final ping = map.npcSpawns.single;
    expect(map.blocked(14, 6), isTrue);
    expect(map.blocked(7, 6), isFalse);

    c.movePlayerBy(0, -3.2);
    c.movePlayerBy(-0.8, 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('TALK TO PING'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(find.byKey(const Key('dialogue_bubble_tap_area')), findsOneWidget);
    final visibleDialogue = tester
        .widgetList<CampaignInstructionText>(
          find.byType(CampaignInstructionText),
        )
        .map((widget) => widget.text)
        .toList();
    expect(visibleDialogue, contains(contains('I’ll come with you')));
    await tester.tap(find.text('CONTINUE'));
    await tester.pump(const Duration(milliseconds: 250));

    c.movePlayerBy(0, -0.25);
    game.keyInput.setValues(-1, -1);
    for (var frame = 0; frame < 12; frame++) {
      game.update(0.05);
    }
    game.keyInput.setZero();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('COLLECT PRACTICE CABLES'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Turn on the server'), findsOneWidget);
    final briefing = tester.widget<Text>(
      find.textContaining('Turn on the server'),
    );
    final highlights = (briefing.textSpan! as TextSpan).children!
        .whereType<TextSpan>();
    expect(
      highlights
          .where((span) => span.style?.color == const Color(0xFF1D4ED8))
          .map((span) => span.text),
      containsAll([
        'Turn on the server',
        'Practice Rack',
        'Connect Computer to Switch',
      ]),
    );
    await tester.tap(find.text('CONTINUE'));
    await tester.pump(const Duration(milliseconds: 250));

    final oldPingX = ping.gx;
    game.keyInput.setValues(1, 1);
    for (var frame = 0; frame < 28; frame++) {
      game.update(0.05);
    }
    game.keyInput.setZero();
    expect(ping.gx, greaterThan(oldPingX + 3));
    expect(c.playerCol - ping.gx, lessThan(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('OPEN PRACTICE RACK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 350));

    for (final name in ['Computer', 'Switch', 'Server']) {
      expect(
        tester.widget<Text>(find.text(name)).style?.color,
        HudPalette.blue,
      );
    }

    c.practiceTopology.getDevice(c.practiceServerId)!.poweredOn = true;
    expect(
      c.connectPracticeCable(
        deviceAId: c.practicePcId,
        deviceBId: c.practiceSwitchId,
        cableType: CableType.straightThrough,
        portAName: 'FastEthernet0',
        portBName: 'FastEthernet0/1',
      ),
      isNull,
    );
    c.practiceTopology.fastForwardTime();
    await tester.pump();
    await tester.tap(find.byKey(const Key('workbench_verify_btn')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('The computer link is up'), findsOneWidget);
    expect(c.tutorialStep, WhiteRoomStep.address);
  });

  test('Networking 2 CLI supports ?, OSPF routing, ACL filtering, PAT overload, and port-security', () {
    final topo = SandboxTopology();
    addTearDown(topo.dispose);

    final pcA = topo.addDevice(DeviceType.pc, const Offset(40, 120))
      ..hostname = 'PC-A';
    final r1 = topo.addDevice(DeviceType.router2911, const Offset(160, 120))
      ..hostname = 'R1';
    final r2 = topo.addDevice(DeviceType.router2911, const Offset(280, 120))
      ..hostname = 'R2';
    final srv = topo.addDevice(DeviceType.server, const Offset(400, 120))
      ..hostname = 'SRV-B';
    final sw = topo.addDevice(DeviceType.switch2960, const Offset(160, 240))
      ..hostname = 'SW1';

    topo.connectDevices(
      deviceAId: pcA.id,
      deviceBId: r1.id,
      requestedCable: CableType.crossOver,
      portAName: 'FastEthernet0',
      portBName: 'GigabitEthernet0/0',
      instantConverge: true,
    );
    topo.connectDevices(
      deviceAId: r1.id,
      deviceBId: r2.id,
      requestedCable: CableType.crossOver,
      portAName: 'GigabitEthernet0/1',
      portBName: 'GigabitEthernet0/0',
      instantConverge: true,
    );
    topo.connectDevices(
      deviceAId: r2.id,
      deviceBId: srv.id,
      requestedCable: CableType.crossOver,
      portAName: 'GigabitEthernet0/1',
      portBName: 'FastEthernet0',
      instantConverge: true,
    );
    topo.fastForwardTime();

    pcA.primaryNic!
      ..ipAddress = '10.1.0.10'
      ..subnetMask = '255.255.255.0';
    pcA.defaultGateway = '10.1.0.1';
    srv.primaryNic!
      ..ipAddress = '10.2.0.20'
      ..subnetMask = '255.255.255.0';
    srv.defaultGateway = '10.2.0.1';

    // Context help (?)
    IosCliEngine.executeIos(topo, r1, '?');
    expect(r1.iosLog.any((l) => l.contains('enable')), isTrue);

    for (final cmd in [
      'en',
      'conf t',
      'int g0/0',
      'ip address 10.1.0.1 255.255.255.0',
      'ip nat inside',
      'no shut',
      'int g0/1',
      'ip address 172.16.0.1 255.255.255.252',
      'ip nat outside',
      'no shut',
      'exit',
      'router ospf 1',
      'router-id 1.1.1.1',
      'network 10.1.0.0 0.0.0.255 area 0',
      'network 172.16.0.0 0.0.0.3 area 0',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, r1, cmd);
    }

    for (final cmd in [
      'en',
      'conf t',
      'int g0/0',
      'ip address 172.16.0.2 255.255.255.252',
      'no shut',
      'int g0/1',
      'ip address 10.2.0.1 255.255.255.0',
      'no shut',
      'exit',
      'router ospf 1',
      'router-id 2.2.2.2',
      'network 172.16.0.0 0.0.0.3 area 0',
      'network 10.2.0.0 0.0.0.255 area 0',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, r2, cmd);
    }

    // Multi-router OSPF forwarding works end-to-end
    final ospfRes = topo.tracePacket(
      sourceDeviceId: pcA.id,
      targetIp: '10.2.0.20',
    );
    expect(ospfRes.success, isTrue);

    // PAT overload + ACL filtering
    for (final cmd in [
      'conf t',
      'access-list 1 permit 10.1.0.0 0.0.0.255',
      'ip nat inside source list 1 interface GigabitEthernet0/1 overload',
      'access-list 101 deny ip host 10.1.0.10 any',
      'access-list 101 permit ip any any',
      'int g0/0',
      'ip access-group 101 in',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, r1, cmd);
    }

    final blocked = topo.tracePacket(
      sourceDeviceId: pcA.id,
      targetIp: '10.2.0.20',
    );
    expect(blocked.success, isFalse);
    expect(blocked.message, contains('[L3/ACL]'));

    // Switch port-security
    for (final cmd in [
      'en',
      'conf t',
      'int fa0/1',
      'switchport mode access',
      'switchport port-security',
      'switchport port-security maximum 2',
      'switchport port-security mac-address sticky',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, sw, cmd);
    }
    final fa01 = sw.getPort('FastEthernet0/1')!;
    expect(fa01.portSecurityEnabled, isTrue);
    expect(fa01.portSecurityMaxMac, 2);
    expect(fa01.portSecuritySticky, isTrue);
  });

  testWidgets(
    'showCampaignCutsceneModal renders 60 FPS illustrated cinematics, toggles pause, advances, and skips',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showCampaignCutsceneModal(
                    context: context,
                    cutscene: CampaignStoryData.cutsceneOpening,
                  ),
                  child: const Text('OPEN CUTSCENE'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN CUTSCENE'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(Dialog), findsNothing);
      expect(find.textContaining('OPERATION BLACKOUT'), findsOneWidget);
      expect(find.text('SCENE 1 / 4'), findsOneWidget);
      expect(find.byType(Image), findsWidgets);

      // Pause / Play toggle
      expect(find.text('PAUSE'), findsOneWidget);
      await tester.tap(find.byKey(const Key('cutscene_pause_btn')));
      await tester.pump();
      expect(find.text('PLAY'), findsOneWidget);
      await tester.tap(find.byKey(const Key('cutscene_pause_btn')));
      await tester.pump();
      expect(find.text('PAUSE'), findsOneWidget);

      // Advance scene manually via NEXT through final CONTINUE (no SKIP button)
      expect(find.text('SKIP'), findsNothing);
      await tester.tap(find.text('NEXT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('SCENE 2 / 4'), findsOneWidget);

      while (find.text('NEXT').evaluate().isNotEmpty) {
        await tester.tap(find.text('NEXT'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.tap(find.text('CONTINUE'));
      await tester.pumpAndSettle();
      expect(find.text('SCENE 4 / 4'), findsNothing);
    },
  );

  testWidgets(
    'showCampaignDialogueModal renders transparent floating speech bubble above anchored character',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showCampaignDialogueModal(
                    context: context,
                    pages: [
                      for (final step in const [
                        WhiteRoomStep.supplies,
                        WhiteRoomStep.link,
                        WhiteRoomStep.address,
                      ])
                        ...CampaignStoryData.whiteRoomPingDialogue(step),
                    ],
                    anchorForSpeaker: (_) => const Offset(400, 260),
                  ),
                  child: const Text('TALK PING'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('TALK PING'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(find.text('PING (CAMPUS CAT)'), findsOneWidget);
      expect(find.text('1/3'), findsOneWidget);

      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();
      expect(find.text('2/3'), findsOneWidget);
      expect(find.text('? SWITCH'), findsOneWidget);

      await tester.ensureVisible(find.text('? SWITCH'));
      await tester.pump();
      await tester.tap(find.text('? SWITCH'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Campus picture:'), findsOneWidget);

      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();
      expect(find.text('CONTINUE'), findsOneWidget);

      await tester.tap(find.text('CONTINUE'));
      await tester.pumpAndSettle();
      expect(find.text('PING (CAMPUS CAT)'), findsNothing);
    },
  );

  testWidgets(
    'showCampaignDialogueModal supports Wuthering Waves choices with return-to-hub questions and proceed branch',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showCampaignDialogueModal(
                    context: context,
                    pages: CampaignStoryData.buildMainGateGilDialogue('Mika'),
                    anchorForSpeaker: (_) => const Offset(280, 250),
                  ),
                  child: const Text('OPEN GIL'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN GIL'));
      await tester.pump();
      expect(find.byKey(const Key('dialogue_choice_0')), findsNothing);
      await tester.pumpAndSettle();

      expect(find.text('CHOOSE WHAT TO ASK'), findsOneWidget);
      expect(find.text('What happened to the campus?'), findsOneWidget);
      expect(find.text('I am Mika, the new BSIT Intern.'), findsOneWidget);

      // Optional question plays answer then returns to the same choice hub
      await tester.tap(find.text('What happened to the campus?'));
      await tester.pumpAndSettle();
      expect(find.text('MIKA'), findsOneWidget);
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();
      expect(find.textContaining('NULL-0'), findsOneWidget);
      expect(find.text('BACK TO CHOICES'), findsOneWidget);

      await tester.tap(find.text('BACK TO CHOICES'));
      await tester.pumpAndSettle();
      expect(find.text('CHOOSE WHAT TO ASK'), findsOneWidget);
      expect(find.text('[OK]'), findsOneWidget);

      // Main proceed choice plays introduction and advances to Page 2 choices
      await tester.tap(find.text('I am Mika, the new BSIT Intern.'));
      await tester.pumpAndSettle();
      expect(find.text('MIKA'), findsOneWidget);
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();
      expect(find.textContaining('follow three leads'), findsOneWidget);
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();

      expect(
        find.text('Got it! Heading to the BSIT Building now.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Got it! Heading to the BSIT Building now.'));
      await tester.pumpAndSettle();
      expect(find.text('CONTINUE'), findsOneWidget);
      await tester.tap(find.text('CONTINUE'));
      await tester.pumpAndSettle();
      expect(find.text('MIKA'), findsNothing);
    },
  );

  test('Pokemon-style NPC mission loop requires accept, solve, report-back, badges, and side-quests', () {
    final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(c.dispose);

    // Phase 1: Chapter 1 waits for NPC accept (! marker on Engr. Marco)
    expect(c.questPhase, ChapterQuestPhase.awaitingAccept);
    expect(c.markerKindForNpc('marco'), QuestMarkerKind.mainAccept);
    expect(c.earnedBadges, isEmpty);

    // Accepting Mission 1 switches phase to inProgress with mission banner
    final acceptOutcome = c.interactWithNpc('marco');
    expect(c.questPhase, ChapterQuestPhase.inProgress);
    expect(acceptOutcome.rewardBanner, contains('MISSION ACCEPTED'));
    expect(c.markerKindForNpc('marco'), QuestMarkerKind.none);

    // Solving BSIT hardware + IP task marks readyToTurnIn (?) without advancing chapterIndex
    c.restockFromPartsShelf();
    c.powerOnBsitServer();
    c.patchBsitLanCables();
    final bsitSrv = c.topology.getDevice(c.bsitServerId)!;
    bsitSrv.primaryNic!
      ..ipAddress = '192.168.10.2'
      ..subnetMask = '255.255.255.0';

    final solvedMsg = c.verifyCurrentChapterTask();
    expect(solvedMsg, contains('Report back'));
    expect(c.chapterIndex, 0);
    expect(c.questPhase, ChapterQuestPhase.readyToTurnIn);
    expect(c.markerKindForNpc('marco'), QuestMarkerKind.mainTurnIn);

    // Reporting back to Marco awards Badge #1, unlocks Study Note 1, and triggers Mission 2 (!) on Kuya Dodong
    final turnInOutcome = c.interactWithNpc('marco');
    expect(turnInOutcome.celebrateNpc, isTrue);
    expect(turnInOutcome.earnedBadge?.id, 'ch1_it_lan');
    expect(turnInOutcome.rewardBanner, contains('FIRST LIGHT BADGE'));
    expect(c.earnedBadges, contains('ch1_it_lan'));
    expect(c.chapterIndex, 1);
    expect(c.questPhase, ChapterQuestPhase.awaitingAccept);
    expect(c.markerKindForNpc('dodong'), QuestMarkerKind.mainAccept);

    // Side-quest on Ate Bea grants extra cables and clears her cyan ! marker
    expect(c.markerKindForNpc('bea'), QuestMarkerKind.sideQuest);
    final sqOutcome = c.interactWithNpc('bea');
    expect(sqOutcome.sideQuestToOffer?.id, 'sq_bea_cables');
    final beforeStraight = c.straightCables;
    final rewardLabel = c.completeSideQuest(sqOutcome.sideQuestToOffer!);
    expect(rewardLabel, contains('+2 STRAIGHT-THROUGH'));
    expect(c.straightCables, beforeStraight + 2);
    expect(c.markerKindForNpc('bea'), QuestMarkerKind.none);
  });

  testWidgets(
    'Chapter 1 BSIT Rack Workbench completes all 4 steps via real UI taps and catches miswiring',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 560);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final campaign = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(campaign.dispose);
      campaign.interactWithNpc('marco');
      campaign.restockFromPartsShelf();

      await tester.pumpWidget(
        MaterialApp(
          home: CampaignRackWorkbenchScreen(
            controller: campaign,
            rackId: 'rack_bsit',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Power on BSIT-Server and assign 192.168.10.2 / 255.255.255.0 through UI
      await tester.tap(find.text('BSIT-Server'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PWR: OFF'));
      await tester.pump();
      expect(find.text('PWR: ON'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '192.168.10.2');
      await tester.tap(find.text('SAVE STATIC IP'));
      await tester.pump();
      await tester.tap(find.text('X'));
      await tester.pumpAndSettle();

      // Negative check: wire BSIT-LabPC(Fa0) directly to BSIT-Server(Fa0)
      await tester.tap(find.byKey(const Key('workbench_cable_btn')));
      await tester.pump();
      await tester.tap(find.text('BSIT-LabPC'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FastEthernet0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BSIT-Server'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FastEthernet0'));
      await tester.pumpAndSettle();

      // Step 2 and Step 4 stay unchecked (2/4) and Verify explains why
      expect(find.byTooltip('TASKS 2/4'), findsOneWidget);
      await tester.tap(find.text('VERIFY TASK'));
      await tester.pump();
      expect(
        find.text(
          'BSIT-Server has no direct link to BSIT-SW1.',
        ),
        findsOneWidget,
      );

      // Ch.1 keeps Ch.5 VLAN 20 link disconnected & reserved ports hidden so Server doesn't look pre-wired
      expect(
        campaign.topology
            .getDevice(campaign.bsitServerId)!
            .getPort('FastEthernet1')!
            .connectedLinkId,
        isNull,
      );

      // Unplug bad direct link between BSIT-LabPC and BSIT-Server
      final badLinkId = campaign.topology
          .getDevice(campaign.bsitLabPcId)!
          .primaryNic!
          .connectedLinkId!;
      await tester.tap(find.byKey(const Key('workbench_unplug_btn')));
      await tester.pump();
      await tester.tap(find.byKey(Key('unplug_link_$badLinkId')));
      await tester.pump();
      expect(
        campaign.topology
            .getDevice(campaign.bsitLabPcId)!
            .primaryNic!
            .connectedLinkId,
        isNull,
      );

      // Reserved Fa1 and Fa0/4 are hidden in Ch.1 port picker while Fa0 & Fa0/1..3 work cleanly
      await tester.tap(find.byKey(const Key('workbench_cable_btn')));
      await tester.pump();
      await tester.tap(find.text('BSIT-Server'));
      await tester.pumpAndSettle();
      expect(find.text('FastEthernet1'), findsNothing);
      await tester.tap(find.text('FastEthernet0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BSIT-SW1'));
      await tester.pumpAndSettle();
      expect(find.text('FastEthernet0/4'), findsNothing);
      await tester.tap(find.text('FastEthernet0/1'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('BSIT-LabPC'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FastEthernet0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BSIT-SW1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FastEthernet0/2'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('workbench_stp_btn')));
      await tester.pump(const Duration(milliseconds: 1500));

      expect(find.byTooltip('TASKS 4/4'), findsOneWidget);
      expect(find.text('[OK]'), findsNWidgets(4));

      // Verify PDU Ping UI succeeds and VERIFY TASK unlocks report-back to Marco
      await tester.tap(find.byKey(const Key('workbench_pdu_btn')));
      await tester.pump();
      await tester.tap(find.text('BSIT-LabPC'));
      await tester.pump();
      await tester.tap(find.text('BSIT-Server'));
      await tester.pump();
      expect(find.textContaining('SUCCESSFUL'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1600));

      await tester.tap(find.text('VERIFY TASK'));
      await tester.pumpAndSettle();
      expect(campaign.questPhase, ChapterQuestPhase.readyToTurnIn);
    },
  );

  test('Building unlock scenes give Ping branching story dialogue', () {
    const expectedWings = {
      2: 'BFPT',
      4: 'BTLED',
      6: 'REGISTRAR',
      8: 'ADMIN',
      10: 'INSTRUCTOR',
    };

    expect(CampaignStoryData.buildingUnlockDialogue(0), isEmpty);
    for (final entry in expectedWings.entries) {
      final pages = CampaignStoryData.buildingUnlockDialogue(
        entry.key,
        playerName: 'Mika',
      );
      expect(pages, hasLength(1));
      final reveal = pages.single;
      expect(reveal.speakerName, 'PING (CAMPUS CAT)');
      expect(reveal.speakerRole, contains(entry.value));
      expect(reveal.text, isNotEmpty);
      expect(reveal.choices, hasLength(2));
      expect(reveal.choices.first.isQuestion, isTrue);
      expect(reveal.choices.first.advancesAfter, isFalse);
      expect(reveal.choices.first.responsePages.single.text, isNotEmpty);
      expect(reveal.choices.last.advancesAfter, isTrue);
      expect(
        reveal.choices.last.responsePages.map((page) => page.speakerName),
        containsAll(['MIKA', 'PING (CAMPUS CAT)']),
      );
    }
  });

  test('Single-home NPC placement, sequential building locks, Ping outdoor guide, and Kuya Gil back-and-forth', () {
    final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(c.dispose);

    // 1. Single-home NPC filtering prevents teleporting across rooms
    expect(c.shouldSpawnNpcInMap('gil', 'campus'), isTrue);
    expect(c.shouldSpawnNpcInMap('kuya_guard', 'campus'), isTrue);
    expect(
      c.shouldSpawnNpcInMap('gil', 'rooms/admin_security_office'),
      isFalse,
    );
    expect(c.shouldSpawnNpcInMap('gil', 'rooms/instr_security_ops'), isFalse);
    expect(c.shouldSpawnNpcInMap('marco', 'campus'), isTrue);
    expect(c.shouldSpawnNpcInMap('marco', 'rooms/it_server_room'), isFalse);
    expect(c.shouldSpawnNpcInMap('cora', 'campus'), isTrue);
    expect(c.shouldSpawnNpcInMap('cora', 'rooms/reg_front_counter'), isFalse);
    expect(c.shouldSpawnNpcInMap('tonyo', 'campus'), isTrue);
    expect(
      c.shouldSpawnNpcInMap('tonyo', 'rooms/bfpt_repair_workshop'),
      isFalse,
    );
    expect(c.shouldSpawnNpcInMap('elena', 'campus'), isTrue);
    expect(c.shouldSpawnNpcInMap('elena', 'rooms/instr_case_lab_a'), isFalse);
    expect(c.shouldSpawnNpcInMap('benjie', 'campus'), isTrue);
    expect(
      c.shouldSpawnNpcInMap('benjie', 'rooms/btled_router_workshop'),
      isFalse,
    );
    expect(c.shouldSpawnNpcInMap('marissa', 'rooms/instr_case_lab_b'), isTrue);
    expect(c.shouldSpawnNpcInMap('marissa', 'rooms/instr_case_lab_c'), isFalse);
    expect(c.shouldSpawnNpcInMap('ping_cat', 'campus'), isTrue);

    // 2. Kuya Gil Main Gate dialogue uses Wuthering Waves choices with alternating speaker responses
    final gatePages = CampaignStoryData.buildMainGateGilDialogue('Alex');
    expect(gatePages.length, 2);
    expect(gatePages[0].speakerName, 'KUYA GIL');
    expect(gatePages[0].choices.length, 2);
    expect(gatePages[0].choices[0].isQuestion, isTrue);
    expect(gatePages[0].choices[0].advancesAfter, isFalse);
    final introChoice = gatePages[0].choices[1];
    expect(introChoice.label, 'I am Alex, the new BSIT Intern.');
    expect(introChoice.advancesAfter, isTrue);
    expect(introChoice.responsePages[0].speakerName, 'ALEX');
    expect(
      introChoice.responsePages[0].portraitAsset,
      'assets/images/portraits/player.png',
    );
    expect(introChoice.responsePages[1].speakerName, 'KUYA GIL');

    // 3. Door locks: before gate check-in, Kuya Gil stops building entry
    const bsitDoor = IsoMapDoor(
      rect: [76, 39, 3, 2],
      toFolder: 'rooms/it_hall_1f',
      label: 'BSIT',
      spawnThere: [13, 8],
    );
    const regDoor = IsoMapDoor(
      rect: [105, 62, 3, 2],
      toFolder: 'rooms/reg_hall_1f',
      label: 'Registrar',
      spawnThere: [12, 8],
    );
    const adminDoor = IsoMapDoor(
      rect: [78, 74, 3, 2],
      toFolder: 'rooms/admin_hall_1f',
      label: 'Admin',
      spawnThere: [12, 8],
    );

    final preGateLock = c.checkDoorAccess(bsitDoor);
    expect(preGateLock?.guardNpcId, 'gil');
    expect(preGateLock?.shouldStartCurrentMission, isFalse);
    expect(preGateLock?.dialoguePages.first.text, contains('off-limits'));

    // After Main Gate check-in, BSIT door starts Marco's mission, Registrar & others stay off-limits
    c.gateWelcomeShown = true;
    expect(c.isObjectiveDoor(bsitDoor), isTrue);
    expect(c.isObjectiveDoor(regDoor), isFalse);
    final bsitAcceptLock = c.checkDoorAccess(bsitDoor);
    expect(bsitAcceptLock?.guardNpcId, 'marco');
    expect(bsitAcceptLock?.shouldStartCurrentMission, isTrue);

    const bfptDoor = IsoMapDoor(
      rect: [51, 61, 1, 2],
      toFolder: 'rooms/bfpt_hall_1f',
      label: 'BFPT',
      spawnThere: [13, 9.6],
    );
    const facultyDoor = IsoMapDoor(
      rect: [51, 79, 1, 2],
      toFolder: 'rooms/instr_hall_1f',
      label: 'FACULTY',
      spawnThere: [13, 10.6],
    );
    const btledDoor = IsoMapDoor(
      rect: [96.5, 38, 2, 1],
      toFolder: 'rooms/btled_hall_1f',
      label: 'BTLED',
      spawnThere: [13, 8.6],
    );

    final regLockCh1 = c.checkDoorAccess(regDoor);
    expect(regLockCh1?.guardNpcId, 'cora');
    expect(regLockCh1?.shouldStartCurrentMission, isFalse);
    expect(regLockCh1?.dialoguePages.first.text, contains('off-limits'));
    expect(regLockCh1?.dialoguePages.first.text, contains('Engr. Marco'));
    expect(c.checkDoorAccess(bfptDoor)?.guardNpcId, 'tonyo');
    expect(c.checkDoorAccess(facultyDoor)?.guardNpcId, 'elena');
    expect(c.checkDoorAccess(btledDoor)?.guardNpcId, 'benjie');
    expect(c.checkDoorAccess(adminDoor)?.guardNpcId, 'alfonso');

    // Outdoor guards warn the player directly that future buildings are off-limits
    c.currentMapFolder = 'campus';
    for (final guard in ['cora', 'tonyo', 'elena', 'benjie', 'alfonso']) {
      final pages = c.dialogueForNpc(guard);
      expect(pages.first.text, contains('off-limits'));
      expect(pages.last.portraitAsset, 'assets/images/portraits/player.png');
    }

    // Outdoor Ping exposes Wuthering Waves choices for directions and beginner explanations
    c.currentMapFolder = 'campus';
    final pingPages = c.dialogueForNpc('ping');
    expect(pingPages.length, 1);
    final pingChoices = pingPages.first.choices;
    expect(pingChoices.length, 4);
    expect(pingChoices[0].label, 'Where should I go next?');
    expect(pingChoices[0].responsePages.first.text, contains('IT Building'));
    expect(pingChoices[0].responsePages.first.text, contains('Engr. Marco'));
    expect(pingChoices[1].label, 'What does this chapter teach?');
    expect(pingChoices[1].responsePages.first.text, contains('IPv4 numbers'));

    // Every chapter briefing provides 2 beginner question choices + 1 advance choice
    for (final ch in OroquietaCampaignController.chapters) {
      final choices = ch.introDialogue.first.choices;
      expect(
        choices
            .where((choice) => choice.isQuestion && !choice.advancesAfter)
            .length,
        greaterThanOrEqualTo(2),
        reason: 'Chapter ${ch.number} needs optional beginner question choices',
      );
      expect(
        choices.any((choice) => !choice.isQuestion && choice.advancesAfter),
        isTrue,
        reason: 'Chapter ${ch.number} needs a main advance choice',
      );
    }

    // Accepting Mission 1 localizes nested choice player bubbles to active nickname
    final prevFullName = NetTraceAppState.instance.fullName;
    final prevNick = NetTraceAppState.instance.nickname;
    final prevGuest = NetTraceAppState.instance.isGuest;
    NetTraceAppState.instance.setProfile(
      fullName: 'Mika Cruz',
      nickname: 'Mika',
    );
    addTearDown(
      () => NetTraceAppState.instance.setProfile(
        fullName: prevFullName,
        nickname: prevNick,
        isGuest: prevGuest,
      ),
    );
    final marcoOutcome = c.interactWithNpc('marco');
    final nestedPlayerBubbles = [
      for (final choice in marcoOutcome.dialoguePages.first.choices)
        for (final p in choice.responsePages)
          if (p.portraitAsset == 'assets/images/portraits/player.png') p,
    ];
    expect(nestedPlayerBubbles.length, 2);
    expect(nestedPlayerBubbles.every((p) => p.speakerName == 'MIKA'), isTrue);
    expect(marcoOutcome.dialoguePages.last.speakerName, 'MIKA');
    expect(c.checkDoorAccess(bsitDoor), isNull);
    expect(c.checkDoorAccess(regDoor), isNotNull);

    // Solve Chapter 1 & turn in -> Mission 2 stays inside IT Building with Kuya Dodong
    c.restockFromPartsShelf();
    c.powerOnBsitServer();
    c.patchBsitLanCables();
    final bsitSrv = c.topology.getDevice(c.bsitServerId)!;
    bsitSrv.primaryNic!
      ..ipAddress = '192.168.10.2'
      ..subnetMask = '255.255.255.0';
    c.verifyCurrentChapterTask();
    c.interactWithNpc('marco');
    expect(c.chapterIndex, 1);
    expect(c.checkDoorAccess(bsitDoor), isNull);
    expect(c.checkDoorAccess(bfptDoor)?.guardNpcId, 'tonyo');

    // Solve Chapter 2 (Day 1 finale) -> Day 2 BFPT unlocks for Tonyo's briefing
    final topo = c.topology;
    IosCliEngine.executeIos(topo, topo.getDevice(c.bsitSwitchId)!, 'en');
    IosCliEngine.executeIos(topo, topo.getDevice(c.bsitSwitchId)!, 'conf t');
    IosCliEngine.executeIos(
      topo,
      topo.getDevice(c.bsitSwitchId)!,
      'banner motd #IT#',
    );
    final coreR1 = topo.getDevice(c.coreRouterId)!;
    for (final cmd in [
      'en',
      'conf t',
      'int g0/0',
      'ip address 192.168.10.1 255.255.255.0',
      'no shut',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, coreR1, cmd);
    }
    bsitSrv.defaultGateway = '192.168.10.1';
    c.interactWithNpc('dodong');
    c.verifyCurrentChapterTask();
    c.interactWithNpc('dodong');
    expect(c.chapterIndex, 2);
    final bfptAcceptLock = c.checkDoorAccess(bfptDoor);
    expect(bfptAcceptLock?.guardNpcId, 'tonyo');
    expect(bfptAcceptLock?.shouldStartCurrentMission, isTrue);

    // Instructor finale & Admin unlock after completing all 12 chapters
    expect(c.checkDoorAccess(adminDoor)?.guardNpcId, 'alfonso');
    c.chapterIndex = 12;
    expect(c.checkDoorAccess(adminDoor), isNull);
    expect(c.checkDoorAccess(facultyDoor), isNull);
  });

  testWidgets(
    'Zone repair LEDs flip online per chapter and interaction bursts/dust self-remove',
    (WidgetTester tester) async {
      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);

      // 1. Offline initially for all 6 buildings; walkway always online
      expect(c.isZoneRepaired(CampusZoneId.walkway), isTrue);
      expect(c.repairedBuildingCount, 0);
      expect(c.isZoneRepaired(CampusZoneId.bsitBuilding), isFalse);
      expect(c.isZoneRepaired(CampusZoneId.registrar), isFalse);
      expect(c.isZoneRepaired(CampusZoneId.bfptBuilding), isFalse);
      expect(c.isZoneRepaired(CampusZoneId.facultyBuilding), isFalse);
      expect(c.isZoneRepaired(CampusZoneId.btledBuilding), isFalse);
      expect(c.isZoneRepaired(CampusZoneId.adminBuilding), isFalse);

      // BSIT switches green once Day 1 (Ch.2) reaches readyToTurnIn and stays repaired after turn-in
      c.interactWithNpc('marco');
      c.restockFromPartsShelf();
      c.powerOnBsitServer();
      c.patchBsitLanCables();
      c.topology.getDevice(c.bsitServerId)!.primaryNic!
        ..ipAddress = '192.168.10.2'
        ..subnetMask = '255.255.255.0';
      c.verifyCurrentChapterTask();
      c.interactWithNpc('marco');
      expect(c.chapterIndex, 1);
      expect(c.isZoneRepaired(CampusZoneId.bsitBuilding), isFalse);
      c.interactWithNpc('dodong');
      final sw = c.topology.getDevice(c.bsitSwitchId)!;
      IosCliEngine.executeIos(c.topology, sw, 'en');
      IosCliEngine.executeIos(c.topology, sw, 'conf t');
      IosCliEngine.executeIos(c.topology, sw, 'banner motd #IT#');
      final coreR1 = c.topology.getDevice(c.coreRouterId)!;
      for (final cmd in [
        'en',
        'conf t',
        'int g0/0',
        'ip address 192.168.10.1 255.255.255.0',
        'no shut',
        'end',
      ]) {
        IosCliEngine.executeIos(c.topology, coreR1, cmd);
      }
      c.topology.getDevice(c.bsitServerId)!.defaultGateway = '192.168.10.1';
      c.verifyCurrentChapterTask();
      expect(c.isZoneRepaired(CampusZoneId.bsitBuilding), isTrue);
      c.interactWithNpc('dodong');
      expect(c.isZoneRepaired(CampusZoneId.bsitBuilding), isTrue);
      expect(c.repairedBuildingCount, 1);
      expect(c.isZoneRepaired(CampusZoneId.bfptBuilding), isFalse);

      // All zones report repaired upon completing Ch.12
      c.chapterIndex = 12;
      expect(c.repairedBuildingCount, 6);
      for (final z in CampusZoneId.values) {
        expect(c.isZoneRepaired(z), isTrue);
      }

      // 2. Burst & footstep dust Flame components mount, render, and self-remove cleanly
      final game = FlameGame();
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();

      final burst = InteractionBurstEffectComponent(
        position: Vector2(120, 140),
        primaryColor: const Color(0xFF38E8FF),
        secondaryColor: const Color(0xFFF3A833),
        showScanRing: true,
        floatingLabel: '+4 STR · +3 XVR',
      );
      final dust = FootstepDustComponent(position: Vector2(100, 120));
      await game.add(burst);
      await game.add(dust);
      await tester.pump();
      expect(burst.isMounted, isTrue);
      expect(dust.isMounted, isTrue);

      // Advance in <=50ms chunks past the 0.68s burst duration
      for (int i = 0; i < 18; i++) {
        game.update(0.05);
      }
      await tester.pump();
      expect(burst.isMounted, isFalse);
      expect(dust.isMounted, isFalse);
    },
  );

  testWidgets(
    'Shaders & bloom overlay, world lighting layers, and settings toggle work cleanly',
    (WidgetTester tester) async {
      final appState = NetTraceAppState.instance;
      final originalSetting = appState.highQualityShaders;
      appState.setHighQualityShaders(true);
      addTearDown(() => appState.setHighQualityShaders(originalSetting));

      // 1. CampusAtmosphereShaderOverlay paints in campus/indoor/white-room modes and hides when disabled
      final uniforms = ValueNotifier<CampusLightingUniforms>(
        const CampusLightingUniforms(
          time: 1.2,
          mode: 0.0,
          online: 0.0,
          camOffset: Offset(0.5, -0.2),
          playerUv: Offset(0.5, 0.5),
        ),
      );
      addTearDown(uniforms.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 450,
              child: CampusAtmosphereShaderOverlay(
                uniformsListenable: uniforms,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(CampusAtmosphereShaderOverlay),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );

      // Cycle indoor blackout -> indoor repaired -> white room
      uniforms.value = const CampusLightingUniforms(
        time: 2.0,
        mode: 1.0,
        online: 0.0,
        camOffset: Offset.zero,
        playerUv: Offset(0.45, 0.52),
      );
      await tester.pump();
      uniforms.value = const CampusLightingUniforms(
        time: 2.5,
        mode: 1.0,
        online: 1.0,
      );
      await tester.pump();
      uniforms.value = const CampusLightingUniforms(
        time: 3.0,
        mode: 2.0,
        online: 1.0,
      );
      await tester.pump();

      // Turning SHADERS & BLOOM off collapses the full-screen shader overlay
      appState.setHighQualityShaders(false);
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(CampusAtmosphereShaderOverlay),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );

      // 2. Settings modal exposes SHADERS & BLOOM and toggles NetTraceAppState
      await tester.binding.setSurfaceSize(const Size(900, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showSettingsModal(context),
                  child: const Text('OPEN SETTINGS'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN SETTINGS'));
      await tester.pumpAndSettle();

      expect(find.text('SHADERS & BLOOM'), findsOneWidget);
      final shadersRow = find.ancestor(
        of: find.text('SHADERS & BLOOM'),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: shadersRow, matching: find.text('OFF')),
        findsOneWidget,
      );
      await tester.ensureVisible(shadersRow);
      await tester.tap(
        find.descendant(of: shadersRow, matching: find.text('OFF')),
      );
      await tester.pumpAndSettle();
      expect(appState.highQualityShaders, isTrue);
      expect(
        find.descendant(of: shadersRow, matching: find.text('ON')),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('DONE'));
      await tester.tap(find.text('DONE'));
      await tester.pumpAndSettle();

      // 3. World shadow and bloom Flame layers mount cleanly without loading errors
      final game = FlameGame();
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();
      final map = IsoMapComponent('campus');
      final shadows = IsoWorldShadowLayer(mapRef: map, isCampus: true);
      final bloom = IsoWorldBloomLayer(
        mapRef: map,
        isCampus: true,
        isRoomOnline: () => true,
      );
      await game.addAll([shadows, bloom]);
      game.update(0.05);
      await tester.pump();
      expect(shadows.isMounted, isTrue);
      expect(bloom.isMounted, isTrue);
    },
  );

  test('Main Gate map shuttle and fence fixes keep asphalt and sidewalk unobstructed', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final campusJson = jsonDecode(
      await rootBundle.loadString('assets/images/campus/map.json'),
    ) as Map<String, dynamic>;
    final objs = (campusJson['objects'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final shuttle = objs.firstWhere((o) => o['name'] == 'shuttle');
    final sFp = (shuttle['footprint'] as List<dynamic>)
        .map((e) => (e as num).toDouble())
        .toList();
    expect(sFp[0], greaterThanOrEqualTo(46.0));
    expect(sFp[1], greaterThanOrEqualTo(92.0));
    expect(sFp[3], lessThanOrEqualTo(94.5));

    final tm = campusJson['tilemap'] as Map<String, dynamic>;
    final tmW = (tm['w'] as num).toInt();
    final tmCells = (tm['data'] as List<dynamic>).cast<int>();
    final shuttleTile =
        tmCells[((sFp[1] + sFp[3]) ~/ 2) * tmW + ((sFp[0] + sFp[2]) ~/ 2)];
    expect(shuttleTile, 4);

    final pillars = objs.where((o) => o['name'] == 'pillar').toList();
    final fences = objs.where((o) => o['name'] == 'fence').toList();
    for (final fence in fences) {
      final ff = (fence['footprint'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList();
      for (final pillar in pillars) {
        final pf = (pillar['footprint'] as List<dynamic>)
            .map((e) => (e as num).toDouble())
            .toList();
        final overlaps =
            ff[0] < pf[2] - 0.05 &&
            ff[2] > pf[0] + 0.05 &&
            ff[1] < pf[3] - 0.05 &&
            ff[3] > pf[1] + 0.05;
        expect(overlaps, isFalse, reason: 'Fence $ff overlaps pillar $pf');
      }
    }
  });

  testWidgets(
    'Grounded isometric shadows and campus surroundings render cleanly',
    (WidgetTester tester) async {
      final game = FlameGame();
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();

      final map = IsoMapComponent('campus')
        ..ox = 3296.0
        ..oy = 240.0
        ..bounds = [1.0, 1.0, 119.0, 99.6]
        ..isLoadedMap = true;

      final ground = CampusSurroundingsGroundComponent(mapRef: map);
      final backProps = CampusSurroundingsPropsComponent(
        mapRef: map,
        foreground: false,
      );
      final frontProps = CampusSurroundingsPropsComponent(
        mapRef: map,
        foreground: true,
      );
      final shadows = IsoWorldShadowLayer(mapRef: map, isCampus: true);

      await game.addAll([ground, backProps, frontProps, shadows]);
      game.update(0.05);
      await tester.pump();

      expect(ground.isMounted, isTrue);
      expect(backProps.isMounted, isTrue);
      expect(frontProps.isMounted, isTrue);
      expect(shadows.isMounted, isTrue);
      expect(backProps.propCount, greaterThan(10));
      expect(frontProps.propCount, greaterThan(10));
      expect(backProps.allPropsStrictlyOutsideCampus, isTrue);
      expect(frontProps.allPropsStrictlyOutsideCampus, isTrue);
    },
  );

  testWidgets(
    'ArrivalBusComponent drives to Main Gate, drops player off, walks in, and self-removes',
    (WidgetTester tester) async {
      final game = FlameGame();
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();

      final map = IsoMapComponent('campus')
        ..ox = 3296.0
        ..oy = 240.0
        ..bounds = [1.0, 1.0, 119.0, 99.6]
        ..isLoadedMap = true;

      int dropCount = 0;
      int walkDoneCount = 0;
      double lastWalkT = 0.0;
      bool sawWalkPhase = false;

      final bus = ArrivalBusComponent(
        mapRef: map,
        onFrameUpdate: (busGx, walkT, inWalkPhase) {
          if (inWalkPhase) {
            sawWalkPhase = true;
            lastWalkT = walkT;
          }
        },
        onDropOff: () => dropCount++,
        onWalkComplete: () => walkDoneCount++,
      );

      await game.add(bus);
      await tester.pump();
      expect(bus.isMounted, isTrue);

      // 1. Approach phase (~1.0s): moving toward stopGx, not dropped off yet
      for (int i = 0; i < 20; i++) {
        game.update(0.05);
      }
      await tester.pump();
      expect(bus.busGx, greaterThan(45.0));
      expect(bus.busGx, lessThanOrEqualTo(bus.stopGx + 0.05));
      expect(dropCount, 0);

      // 2. Curb stop (~1.9s): braking + door opens + player steps off
      for (int i = 0; i < 18; i++) {
        game.update(0.05);
      }
      await tester.pump();
      expect(bus.braking, isTrue);
      expect(bus.doorOpen, isTrue);
      expect(dropCount, 1);

      // 3. Gate walk & departure (~3.5s): player finishes walking through gate
      for (int i = 0; i < 32; i++) {
        game.update(0.05);
      }
      await tester.pump();
      expect(sawWalkPhase, isTrue);
      expect(lastWalkT, closeTo(1.0, 0.01));
      expect(walkDoneCount, 1);
      expect(bus.busGx, greaterThan(bus.stopGx));

      // 4. Finish coasting off-screen -> component removes itself cleanly
      for (int i = 0; i < 40; i++) {
        game.update(0.05);
      }
      await tester.pump();
      expect(bus.isMounted, isFalse);
    },
  );

  test('All 32 student NPCs load sheets, portraits, single-home spawns, and choices', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(c.dispose);

    const expectedStudents = [
      'joshua',
      'clarisse',
      'kenji',
      'bianca',
      'lance',
      'hazel',
      'ivan',
      'jasmine',
      'gio',
      'pamela',
      'troy',
      'abby',
      'nathan',
      'cecille',
      'mark',
      'yna',
      'ryan',
      'lyka',
      'jerome',
      'samantha',
      'kurt',
      'denise',
      'harold',
      'janelle',
      'rico',
      'tin',
      'ace',
      'bryan',
      'mae',
      'luis',
      'sofia',
      'ethan',
    ];

    final mapCache = <String, Map<String, dynamic>>{};
    for (final sid in expectedStudents) {
      expect(FlameSpriteRegistry.cast.containsKey(sid), isTrue, reason: sid);
      final home = OroquietaCampaignController.npcHomeFolder[sid];
      expect(home, isNotNull, reason: 'Missing home folder for $sid');
      expect(c.shouldSpawnNpcInMap(sid, home!), isTrue);
      final otherRoom = home == 'campus' ? 'rooms/it_hall_1f' : 'campus';
      expect(c.shouldSpawnNpcInMap(sid, otherRoom), isFalse);

      // Verify sprite sheet 384x576 & 48x48 portrait assets load cleanly
      final sheetBytes = await rootBundle.load(
        'assets/images/characters/$sid.png',
      );
      final sh = sheetBytes.buffer.asByteData();
      expect(sh.getUint32(16), 384, reason: '$sid sheet width');
      expect(sh.getUint32(20), 576, reason: '$sid sheet height');

      final portBytes = await rootBundle.load(
        'assets/images/portraits/$sid.png',
      );
      final ph = portBytes.buffer.asByteData();
      expect(ph.getUint32(16), 48, reason: '$sid portrait width');
      expect(ph.getUint32(20), 48, reason: '$sid portrait height');

      // Verify spawn point exists in home map.json
      final mPath = home == 'campus'
          ? 'assets/images/campus/map.json'
          : 'assets/images/$home/map.json';
      final mapData = mapCache[mPath] ??= jsonDecode(
        await rootBundle.loadString(mPath),
      ) as Map<String, dynamic>;
      final spawns = (mapData['spawn_points'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      expect(
        spawns.any((sp) => sp['id'] == sid || sp['sprite_id'] == sid),
        isTrue,
        reason: '$sid missing in $mPath',
      );

      // Verify interactive Wuthering Waves choices dialogue
      final pages = c.dialogueForNpc(sid);
      expect(pages.length, 1);
      expect(pages.first.portraitAsset, 'assets/images/portraits/$sid.png');
      expect(pages.first.choices.length, 2);
      expect(pages.first.choices.first.isQuestion, isTrue);
    }

    // Outdoor students react when campaign completes
    final offlineJoshua = c.dialogueForNpc('joshua').first.text;
    c.chapterIndex = 12;
    final onlineJoshua = c.dialogueForNpc('joshua').first.text;
    expect(onlineJoshua, isNot(equals(offlineJoshua)));
  });

  testWidgets(
    'Rack links surface fault badges and tapping reveals diagnostic tip',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 560);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);
      final topo = c.topology;

      // 1. Engine linkFaultTag & diagnoseLinkFault cover L1, L2, Power, and STP faults
      final caseALinkId = topo
          .getDevice(c.caseAPcId)!
          .primaryNic!
          .connectedLinkId!;
      final caseALink = topo.links.firstWhere((l) => l.id == caseALinkId);
      expect(topo.linkFaultTag(caseALink), 'LINK DOWN');
      expect(topo.diagnoseLinkFault(caseALink), contains('no carrier'));

      final bfptSensorLinkId = topo
          .getDevice(c.bfptSensorPcId)!
          .primaryNic!
          .connectedLinkId!;
      final bfptSensorLink = topo.links.firstWhere(
        (l) => l.id == bfptSensorLinkId,
      );
      expect(topo.linkFaultTag(bfptSensorLink), 'ADMIN SHUT');

      final facPcLinkId = topo
          .getDevice(c.facultyPcId)!
          .primaryNic!
          .connectedLinkId!;
      final facPcLink = topo.links.firstWhere((l) => l.id == facPcLinkId);
      expect(topo.linkFaultTag(facPcLink), isNull);

      // 2. Tapping the CaseA-PC fault badge in Instructor Rack shows the L1 reason banner
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignRackWorkbenchScreen(
            controller: c,
            rackId: 'rack_faculty',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final badgeFinder = find.byKey(Key('fault_badge_$caseALinkId'));
      expect(badgeFinder, findsOneWidget);
      await tester.ensureVisible(badgeFinder);
      await tester.tap(badgeFinder);
      await tester.pump();
      expect(find.textContaining('CaseA-PC<->Faculty-SW1'), findsOneWidget);
    },
  );

  testWidgets(
    'Rack workbench toolbar fits without scroll and task drawer slides shut/open',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 420);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);
      c.interactWithNpc('marco');

      await tester.pumpWidget(
        MaterialApp(
          home: CampaignRackWorkbenchScreen(controller: c, rackId: 'rack_bsit'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Toolbar controls fit on a narrow mobile viewport without horizontal scroll
      expect(find.byKey(const Key('workbench_back_btn')), findsOneWidget);
      expect(find.byKey(const Key('workbench_select_btn')), findsOneWidget);
      expect(find.byKey(const Key('workbench_cable_btn')), findsOneWidget);
      expect(find.byKey(const Key('workbench_pdu_btn')), findsOneWidget);
      expect(find.byKey(const Key('workbench_unplug_btn')), findsOneWidget);
      expect(find.byKey(const Key('workbench_stp_btn')), findsOneWidget);
      expect(find.byKey(const Key('workbench_scope_toggle')), findsOneWidget);
      expect(find.byKey(const Key('workbench_tasks_toggle')), findsOneWidget);
      expect(find.byKey(const Key('workbench_tray_toggle')), findsOneWidget);
      expect(find.byKey(const Key('workbench_verify_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Slide checklist closed with close handle and reopen with edge pull tab
      expect(
        find.byKey(const Key('workbench_tasks_close_handle')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('workbench_tasks_close_handle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workbench_tasks_pull_tab')), findsOneWidget);

      await tester.tap(find.byKey(const Key('workbench_tasks_pull_tab')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('workbench_tasks_close_handle')),
        findsOneWidget,
      );

      // Optional HINT button opens task hint dialog and closes cleanly
      await tester.tap(find.byKey(const Key('workbench_hint_btn')));
      await tester.pumpAndSettle();
      expect(find.text('TASK HINT'), findsOneWidget);
      await tester.tap(find.text('GOT IT'));
      await tester.pumpAndSettle();
      expect(find.text('TASK HINT'), findsNothing);
    },
  );

  testWidgets(
    'Device inspector handles mobile soft keyboard without CLI overflow and keeps unsent drafts',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);
      c.interactWithNpc('marco');

      await tester.pumpWidget(
        MaterialApp(
          home: CampaignRackWorkbenchScreen(controller: c, rackId: 'rack_bsit'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // 1. Open BSIT-SW1 (IOS CLI), type an unsent command with mobile keyboard open
      await tester.tap(find.text('BSIT-SW1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('IOS CLI'));
      await tester.pumpAndSettle();

      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pump();

      final iosField = find.byType(TextField).first;
      await tester.enterText(iosField, 'conf t');
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Close without sending and reopen: draft IOS command & tab remain intact
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      await tester.tap(find.text('X'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('BSIT-SW1'));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == 'conf t',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('X'));
      await tester.pumpAndSettle();

      // 2. Open BSIT-LabPC, enter unsent static IP & Command Prompt text under keyboard
      await tester.tap(find.text('BSIT-LabPC'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '192.168.10.55');
      await tester.tap(find.text('COMMAND PROMPT'));
      await tester.pumpAndSettle();

      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, 'ping 192.168.10.2');
      await tester.pump();
      expect(tester.takeException(), isNull);

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      await tester.tap(find.text('X'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('BSIT-LabPC'));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == 'ping 192.168.10.2',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('IP CONFIG'));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == '192.168.10.55',
        ),
        findsOneWidget,
      );
    },
  );

  test('Beginner field labs resolve room props, grant cables, and persist in saves', () {
    expect(BeginnerFieldLabSpec.allLabs.length, 6);
    expect(
      BeginnerFieldLabSpec.forRoomAndProp('it_model_room', 'desk')?.id,
      'lab_osi_stack',
    );
    expect(
      BeginnerFieldLabSpec.forRoomAndProp(
        'bfpt_packaging_lab',
        'steel_table',
      )?.id,
      'lab_rj45_crimper',
    );
    expect(
      BeginnerFieldLabSpec.forRoomAndProp('btled_math_lab', 'desk')?.id,
      'lab_binary_subnet',
    );
    expect(
      BeginnerFieldLabSpec.forRoomAndProp(
        'admin_conference_room',
        'screen',
      )?.id,
      'lab_wifi_firewall',
    );

    final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(c.dispose);
    final beforeStraight = c.straightCables;
    final beforeCross = c.crossCables;

    final lab = BeginnerFieldLabSpec.byId('lab_rj45_crimper')!;
    final reward = c.completeFieldLab(lab);
    expect(reward, contains('+2 STRAIGHT-THROUGH'));
    expect(c.straightCables, beforeStraight + 2);
    expect(c.crossCables, beforeCross + 1);
    expect(c.completedFieldLabs, contains('lab_rj45_crimper'));

    c.saveProgress(1);
    final savedSlot = NetTraceAppState.instance.latestSaveSlot!;
    expect(savedSlot.completedFieldLabs, contains('lab_rj45_crimper'));

    final restored = OroquietaCampaignController(
      initialSave: savedSlot,
      enforceNpcQuestLoop: true,
    );
    addTearDown(restored.dispose);
    expect(restored.completedFieldLabs, contains('lab_rj45_crimper'));
  });

  testWidgets(
    'Beginner T568B Cable Crimper & 8-Bit Binary Decoder labs run interactively',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(844, 420);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);
      final startStraight = c.straightCables;
      final startCross = c.crossCables;

      // 1. T568B Cable Crimper modal
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showBeginnerFieldLabModal(
                  context: context,
                  controller: c,
                  lab: BeginnerFieldLabSpec.byId('lab_rj45_crimper')!,
                ),
                child: const Text('OPEN CRIMPER'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN CRIMPER'));
      await tester.pumpAndSettle();

      for (final pin in ['W-O', 'O', 'W-G', 'BL', 'W-BL', 'G', 'W-BR', 'BR']) {
        await tester.tap(find.byKey(Key('crimper_wire_$pin')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('crimper_crimp_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Straight-Through'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Console'));
      await tester.pumpAndSettle();

      expect(find.text('LAB PASSED'), findsOneWidget);
      expect(c.straightCables, startStraight + 2);
      expect(c.crossCables, startCross + 1);
      await tester.tap(find.byKey(const Key('field_lab_done_btn')));
      await tester.pumpAndSettle();

      // 2. 8-Bit Binary Decoder modal
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showBeginnerFieldLabModal(
                  context: context,
                  controller: c,
                  lab: BeginnerFieldLabSpec.byId('lab_binary_subnet')!,
                ),
                child: const Text('OPEN BINARY'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN BINARY'));
      await tester.pumpAndSettle();

      // Build 192 = 128 + 64
      await tester.tap(find.byKey(const Key('binary_bit_128')));
      await tester.tap(find.byKey(const Key('binary_bit_64')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('binary_check_btn')));
      await tester.pumpAndSettle();

      // Build 168 = 128 + 32 + 8
      await tester.tap(find.byKey(const Key('binary_bit_128')));
      await tester.tap(find.byKey(const Key('binary_bit_32')));
      await tester.tap(find.byKey(const Key('binary_bit_8')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('binary_check_btn')));
      await tester.pumpAndSettle();

      // Pick Broadcast address
      await tester.tap(find.text('192.168.1.255'));
      await tester.pumpAndSettle();
      expect(find.text('LAB PASSED'), findsOneWidget);
      expect(c.hasConsoleCable, isTrue);
      expect(c.completedFieldLabs, contains('lab_binary_subnet'));
    },
  );

  testWidgets(
    'Field Guide FIELD LABS tab launches beginner Port Matcher and marks DONE',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () =>
                    showRackWorkbenchModal(context: context, controller: c),
                child: const Text('OPEN GUIDE'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN GUIDE'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('FIELD LABS (0/6)'));
      await tester.pumpAndSettle();
      expect(find.text('PORT & SERVICE MATCHER'), findsOneWidget);

      final playBtn = find.byKey(const Key('guide_play_lab_port_gatekeeper'));
      await tester.scrollUntilVisible(
        playBtn,
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(playBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('PORT 80'));
      await tester.pumpAndSettle();
      expect(find.text('Try another answer.'), findsOneWidget);
      expect(find.textContaining('HTTPS=443'), findsNothing);

      for (final port in ['PORT 443', 'PORT 67 / 68', 'PORT 53', 'PORT 22']) {
        await tester.tap(find.text(port));
        await tester.pumpAndSettle();
      }
      expect(find.text('LAB PASSED'), findsOneWidget);
      await tester.tap(find.byKey(const Key('field_lab_done_btn')));
      await tester.pumpAndSettle();

      expect(find.text('FIELD LABS (1/6)'), findsOneWidget);
      expect(c.completedFieldLabs, contains('lab_port_gatekeeper'));
    },
  );

  testWidgets('Wi-Fi field lab shows channel names without answer clues', (
    tester,
  ) async {
    final controller = OroquietaCampaignController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showBeginnerFieldLabModal(
                context: context,
                controller: controller,
                lab: BeginnerFieldLabSpec.byId('lab_wifi_firewall')!,
              ),
              child: const Text('OPEN FIELD LAB'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN FIELD LAB'));
    await tester.pumpAndSettle();

    for (final channel in [
      'Channel 1',
      'Channel 3',
      'Channel 6',
      'Channel 11',
    ]) {
      expect(find.text(channel), findsOneWidget);
    }
    expect(find.textContaining('(CLEAR)'), findsNothing);
    await tester.tap(find.text('Channel 3'));
    await tester.pumpAndSettle();
    expect(find.text('Try another answer.'), findsOneWidget);
    expect(find.textContaining('Pick Channel 11'), findsNothing);
    await tester.tap(find.text('Channel 11'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PART 2/2'), findsOneWidget);
  });

  testWidgets('Dialogue typewriter reveals the full line before advancing', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const firstLine = 'The router forwards packets to the next network.';
    const pages = [
      DialoguePage(
        speakerName: 'KUYA MARCO',
        speakerRole: 'IT LAB LEAD',
        portraitAsset: 'assets/images/portraits/marco.png',
        text: firstLine,
      ),
      DialoguePage(
        speakerName: 'KUYA MARCO',
        speakerRole: 'IT LAB LEAD',
        portraitAsset: 'assets/images/portraits/marco.png',
        text: 'The switch connects devices in one LAN.',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () =>
                  showCampaignDialogueModal(context: context, pages: pages),
              child: const Text('OPEN DIALOGUE'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OPEN DIALOGUE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));

    expect(
      tester
          .widget<CampaignInstructionText>(find.byType(CampaignInstructionText))
          .text,
      isNot(firstLine),
    );

    expect(find.text('SHOW ALL'), findsOneWidget);
    await tester.tap(find.text('SHOW ALL'));
    await tester.pump();
    expect(
      tester
          .widget<CampaignInstructionText>(find.byType(CampaignInstructionText))
          .text,
      firstLine,
    );
    expect(find.text('1/2'), findsOneWidget);

    await tester.tap(find.text('NEXT'));
    await tester.pump();
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets(
    'Dialogue bubble taps to proceed and keeps NEXT button inside mobile viewport',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 390);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const pages = [
        DialoguePage(
          speakerName: 'KUYA MARCO',
          speakerRole: 'IT LAB LEAD',
          portraitAsset: 'assets/images/portraits/marco.png',
          text: 'First line of a tall anchored dialogue box near the top.',
        ),
        DialoguePage(
          speakerName: 'KUYA MARCO',
          speakerRole: 'IT LAB LEAD',
          portraitAsset: 'assets/images/portraits/marco.png',
          text: 'Second line closes when you tap the bubble.',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showCampaignDialogueModal(
                  context: context,
                  pages: pages,
                  anchorForSpeaker: (_) => const Offset(400, 140),
                ),
                child: const Text('OPEN DIALOGUE'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN DIALOGUE'));
      await tester.pumpAndSettle();

      // NEXT button stays inside the 390px viewport even when anchored below a near-top speaker
      final nextRect = tester.getRect(find.text('NEXT'));
      expect(nextRect.bottom, lessThanOrEqualTo(390.0));

      // Tapping the dialogue bubble advances from page 1 to page 2
      await tester.tap(find.byKey(const Key('dialogue_bubble_tap_area')));
      await tester.pumpAndSettle();
      expect(
        find.text('Second line closes when you tap the bubble.'),
        findsOneWidget,
      );

      // Tapping the dialogue bubble on the last page closes it
      await tester.tap(find.byKey(const Key('dialogue_bubble_tap_area')));
      await tester.pumpAndSettle();
      expect(
        find.text('Second line closes when you tap the bubble.'),
        findsNothing,
      );
    },
  );

  test('Main story rack and workstation tasks only unlock in the target mission room', () {
    final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(c.dispose);

    // Before completing Ch.1 lessons 1..3, Semi-Boss rack stays locked behind Lesson 1/3
    c.transitionToMap(
      targetFolder: 'rooms/it_server_room',
      spawnGx: 1.6,
      spawnGy: 1.6,
    );
    expect(
      c.storyTaskBlockReasonForCurrentRoom(),
      contains('Finish Lesson 1/3 in HELP DESK LOBBY'),
    );

    // Once Ch.1 lessons are completed, accepting Mission 1 with Marco is required
    c.completeCurrentChapterLessonsForTest();
    expect(
      c.storyTaskBlockReasonForCurrentRoom(),
      contains('Engr. Marco Dela Cruz first'),
    );

    // Accept Mission 1, then enter wrong BSIT room (Help Desk)
    c.interactWithNpc('marco');
    c.transitionToMap(
      targetFolder: 'rooms/it_help_desk',
      spawnGx: 1.6,
      spawnGy: 1.6,
    );
    expect(
      c.storyTaskBlockReasonForCurrentRoom(),
      contains('Wrong room for Ch.1 rack!'),
    );
    expect(c.storyTaskBlockReasonForCurrentRoom(), contains('IT Server Room'));

    // Entering the target mission room unlocks the rack task, while another room's rack stays blocked
    c.transitionToMap(
      targetFolder: 'rooms/it_computer_lab1',
      spawnGx: 1.6,
      spawnGy: 1.6,
    );
    expect(
      c.storyTaskBlockReasonForCurrentRoom(isRack: true),
      contains('Wrong room for Ch.1 rack!'),
    );
    expect(c.storyTaskBlockReasonForCurrentRoom(isRack: false), isNull);

    c.transitionToMap(
      targetFolder: 'rooms/it_server_room',
      spawnGx: 1.6,
      spawnGy: 1.6,
    );
    expect(c.storyTaskBlockReasonForCurrentRoom(isRack: true), isNull);
    expect(
      c.storyTaskBlockReasonForCurrentRoom(isRack: false),
      contains('Wrong room for Ch.1 workstation!'),
    );

    // Every chapter defines at least one valid target room
    for (int ch = 1; ch <= 12; ch++) {
      expect(
        OroquietaCampaignController.targetRoomFoldersForChapter(ch),
        isNotEmpty,
      );
    }

    // Completed campaign unlocks free play across all rooms
    c.chapterIndex = 12;
    c.transitionToMap(
      targetFolder: 'rooms/it_help_desk',
      spawnGx: 1.6,
      spawnGy: 1.6,
    );
    expect(c.storyTaskBlockReasonForCurrentRoom(), isNull);
  });

  testWidgets(
    'Continuing from a saved slot resumes directly without auto Marco dialogue',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const saved = CampaignSaveSlot(
        slotId: 1,
        chapterIndex: 0,
        chapterTitle: 'CH.1: FIRST LIGHT IN BSIT',
        buildingName: 'IT Server Room (1F-R1)',
        mapFolder: 'rooms/it_server_room',
        playerCol: 1.6,
        playerRow: 1.6,
        hasSpareRouter: false,
        straightCables: 4,
        crossCables: 3,
        hasConsoleCable: true,
        questPhaseName: 'inProgress',
        savedAtLabel: '2026-12-03 21:30',
      );

      await tester.pumpWidget(
        const MaterialApp(home: IsometricCampusScreen(initialSave: saved)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byKey(const Key('dialogue_bubble_tap_area')), findsNothing);
      expect(find.text('Enter Tutorial'), findsNothing);
      expect(find.text('ENGR. MARCO DELA CRUZ'), findsNothing);
      expect(find.byKey(const Key('hud_exit_btn')), findsOneWidget);
    },
  );

  test('Each NPC always speaks their own dialogue and portrait', () {
    final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(c.dispose);
    c.gateWelcomeShown = true;

    // In Chapter 2, Marco must speak Marco's own lines, not Dodong's
    c.chapterIndex = 1;
    final marcoPages = c.dialogueForNpc('marco');
    expect(marcoPages.first.speakerName, 'ENGR. MARCO DELA CRUZ');
    expect(marcoPages.first.portraitAsset, contains('marco.png'));

    // Inside IT Server Room, student Nathan must speak Nathan's lines, not roomStoryMap's Marco
    c.transitionToMap(
      targetFolder: 'rooms/it_server_room',
      spawnGx: 1.6,
      spawnGy: 1.6,
    );
    final nathanPages = c.dialogueForNpc('nathan');
    expect(nathanPages.first.portraitAsset, contains('nathan.png'));
    expect(nathanPages.first.speakerName, contains('NATHAN'));

    // Inside IT Help Desk, Ate Bea must speak Bea's own lines
    c.transitionToMap(
      targetFolder: 'rooms/it_help_desk',
      spawnGx: 1.6,
      spawnGy: 1.6,
    );
    final beaPages = c.dialogueForNpc('bea');
    expect(beaPages.first.portraitAsset, contains('bea.png'));
  });

  testWidgets('Deleting a save requires confirmation', (tester) async {
    final state = NetTraceAppState.instance;
    final snapshot = state.toAccountSnapshotJson();
    addTearDown(() => state.applyAccountSnapshotJson(snapshot));
    final campaign = OroquietaCampaignController()..saveProgress(1);
    addTearDown(campaign.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () =>
                    showSaveSlotsModal(context: context, isSaveMode: false),
                child: const Text('Open saves'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open saves'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DEL').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(state.saveSlots[1], isNotNull);

    await tester.tap(find.text('DEL').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(state.saveSlots[1], isNull);
  });

  test('New games and chapter actions never overwrite existing save slots automatically', () {
    NetTraceAppState.instance.signOut();
    final first = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(first.dispose);
    first.chapterIndex = 3;
    first.transitionToMap(
      targetFolder: 'rooms/bfpt_sensor_control',
      spawnGx: 2.0,
      spawnGy: 2.0,
    );
    first.saveProgress(1);
    expect(NetTraceAppState.instance.saveSlots[1]?.chapterIndex, 3);
    expect(
      NetTraceAppState.instance.saveSlots[1]?.mapFolder,
      'rooms/bfpt_sensor_control',
    );

    // Starting a new campaign or completing a field lab must not overwrite Slot 1
    final fresh = OroquietaCampaignController(enforceNpcQuestLoop: true);
    addTearDown(fresh.dispose);
    fresh.completeFieldLab(BeginnerFieldLabSpec.byId('lab_osi_stack')!);
    expect(NetTraceAppState.instance.saveSlots[1]?.chapterIndex, 3);
    expect(
      NetTraceAppState.instance.saveSlots[1]?.mapFolder,
      'rooms/bfpt_sensor_control',
    );
  });

  testWidgets(
    'Lesson-first pacing, visual example cards, quiz retry, and save backfill work',
    (tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);

      // Strict 1-by-1 order in Chapter 1
      expect(c.isRoomLessonUnlocked('it_help_desk'), isTrue);
      expect(c.isRoomLessonUnlocked('it_computer_lab1'), isFalse);
      expect(c.isRoomLessonUnlocked('it_server_room'), isFalse);
      expect(c.areCurrentChapterLessonsComplete, isFalse);

      c.completeRoomLesson('it_help_desk');
      expect(c.isRoomLessonUnlocked('it_computer_lab1'), isTrue);
      expect(c.isRoomLessonUnlocked('it_server_room'), isFalse);

      c.completeRoomLesson('it_computer_lab1');
      expect(c.isRoomLessonUnlocked('it_server_room'), isTrue);

      c.completeRoomLesson('it_server_room');
      expect(c.areCurrentChapterLessonsComplete, isTrue);

      // Visual Example Card + wrong-answer explanation + retry inside floating dialogue bubble
      final pages =
          CampaignStoryData.roomStoryMap['it_help_desk']!.dialoguePages;
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showCampaignDialogueModal(
                    context: context,
                    pages: pages,
                  );
                },
                child: const Text('OPEN LESSON'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN LESSON'));
      await tester.pumpAndSettle();

      // Page 1: plain-English story & "What is it?" intro -> NEXT to Page 2
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();

      // Page 2: Visual Example Card + realistic diagram
      expect(find.byKey(const Key('dialogue_example_card')), findsOneWidget);
      expect(
        find.byKey(const Key('dialogue_realistic_visual')),
        findsOneWidget,
      );
      expect(find.text('PING SCANNER · ROOM TRACE'), findsOneWidget);

      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();

      // Page 3: Quiz options must use uniform A./B./C. markers (no highlighted right answer)
      expect(find.text('A.'), findsOneWidget);
      expect(find.text('B.'), findsOneWidget);
      expect(find.text('C.'), findsOneWidget);
      expect(find.byKey(const Key('dialogue_example_card')), findsNothing);
      expect(find.textContaining(RegExp(r'^\? ')), findsNothing);
      final options = pages.last.choices.map(
        (choice) => tester.widget<Text>(find.text(choice.label)),
      );
      expect(options.map((option) => option.style).toSet(), hasLength(1));
      expect(options.every((option) => option.textSpan == null), isTrue);

      await tester.tap(find.text(pages.last.choices.first.label));
      await tester.pumpAndSettle();
      expect(find.text('Try another answer.'), findsOneWidget);
      expect(
        find.textContaining('Routers separate different networks'),
        findsNothing,
      );

      await tester.tap(find.text('BACK TO CHOICES'));
      await tester.pumpAndSettle();
      expect(find.text('A.'), findsOneWidget);

      // Tap right choice -> advances and finishes
      await tester.tap(find.text(pages.last.choices[1].label));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CONTINUE'));
      await tester.pumpAndSettle();
      expect(result, contains('A Switch'));

      // Older save slot without completedRoomLessons backfills completed chapters
      final legacySave = const CampaignSaveSlot(
        slotId: 2,
        chapterIndex: 2,
        chapterTitle: 'CH.3: COLD CHAIN',
        buildingName: 'BFPT',
        playerCol: 10,
        playerRow: 10,
        hasSpareRouter: false,
        straightCables: 2,
        crossCables: 0,
        hasConsoleCable: true,
        savedAtLabel: '2026-12-04 09:00',
      );
      final loaded = OroquietaCampaignController(initialSave: legacySave);
      addTearDown(loaded.dispose);
      expect(
        loaded.completedRoomLessons,
        containsAll([
          'it_help_desk',
          'it_computer_lab1',
          'it_server_room',
          'it_model_room',
          'it_console_room',
          'it_noc_office',
        ]),
      );
      expect(loaded.nextLessonRoomSlug, 'bfpt_cold_entrance');
    },
  );

  test(
    'All 36 room leads include visual scanner diagrams, Field Lab aliases resolve, and Kenji speaks rival lines',
    () {
      expect(BeginnerFieldLabSpec.byId('lab_t568b')?.id, 'lab_rj45_crimper');
      expect(
        BeginnerFieldLabSpec.byId('lab_port_matcher')?.id,
        'lab_port_gatekeeper',
      );
      expect(
        BeginnerFieldLabSpec.byId('lab_wifi_acl')?.id,
        'lab_wifi_firewall',
      );

      for (final entry in CampaignStoryData.roomStoryMap.values) {
        expect(
          entry.dialoguePages.any((p) => p.exampleCard?.visualKind != null),
          isTrue,
          reason: 'Room ${entry.roomId} must include a visual scanner diagram',
        );
        if (entry.linkedFieldLabId != null) {
          expect(
            BeginnerFieldLabSpec.byId(entry.linkedFieldLabId!),
            isNotNull,
            reason: 'Linked lab ${entry.linkedFieldLabId} in ${entry.roomId} must resolve',
          );
        }
      }

      final c = OroquietaCampaignController(enforceNpcQuestLoop: true);
      addTearDown(c.dispose);
      final kenjiPages = c.dialogueForNpc('kenji');
      expect(kenjiPages.first.speakerName, 'KENJI TANAKA');
      expect(kenjiPages.first.portraitAsset, contains('kenji.png'));
    },
  );

  testWidgets('Auto-save reserves Slot 1 and preserves manual slots with thumbnails', (
    tester,
  ) async {
    final state = NetTraceAppState.instance;
    final snapshot = state.toAccountSnapshotJson();
    addTearDown(() => state.applyAccountSnapshotJson(snapshot));

    final campaign = OroquietaCampaignController()..chapterIndex = 2;
    addTearDown(campaign.dispose);

    // 1x1 transparent PNG
    const tinyPngBase64 =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

    campaign.saveProgress(2, tinyPngBase64);
    expect(state.activeSaveSlot, 2);
    expect(state.saveSlots[2]?.chapterIndex, 2);
    expect(state.saveSlots[2]?.previewImageBase64, tinyPngBase64);

    // Subsequent auto-save (no targetSlot) must write to Slot 1, never Slot 2.
    campaign.chapterIndex = 4;
    campaign.saveProgress();
    expect(state.saveSlots[1]?.chapterIndex, 4);
    expect(state.saveSlots[2]?.chapterIndex, 2);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSaveSlotsModal(
                context: context,
                isSaveMode: true,
                activeController: campaign,
              ),
              child: const Text('Open save slots'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open save slots'));
    await tester.pumpAndSettle();

    expect(find.text('AUTO SAVE'), findsOneWidget);
    expect(find.text('AUTO ONLY'), findsOneWidget);
    // Only Slot 2 and Slot 3 expose manual SAVE buttons.
    expect(find.text('SAVE'), findsNWidgets(2));
    // Slot 2 renders its memory thumbnail.
    expect(find.byType(Image), findsWidgets);
  });

  testWidgets('Top-right HUD dock slides right on world tap and returns on arrow tap',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final saveSlot = CampaignSaveSlot(
      slotId: 1,
      chapterIndex: 1,
      mapFolder: 'campus',
      buildingName: 'Campus',
      chapterTitle: 'Chapter 1',
      playerRow: 10,
      playerCol: 10,
      straightCables: 2,
      crossCables: 0,
      hasConsoleCable: false,
      hasSpareRouter: false,
      savedAtLabel: 'Now',
      updatedAtMs: 1,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: IsometricCampusScreen(initialSave: saveSlot),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final menuOpacityFinder = find.ancestor(
      of: find.byKey(const Key('hud_menu_btn')),
      matching: find.byType(AnimatedOpacity),
    );
    final arrowOpacityFinder = find.ancestor(
      of: find.byKey(const Key('hud_dock_expand_btn')),
      matching: find.byType(AnimatedOpacity),
    );

    expect(tester.widget<AnimatedOpacity>(menuOpacityFinder.first).opacity, 1.0);
    expect(tester.widget<AnimatedOpacity>(arrowOpacityFinder.first).opacity, 0.0);

    // Tap open world area -> dock slides off and arrow appears
    await tester.tapAt(const Offset(400, 210));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));

    expect(tester.widget<AnimatedOpacity>(menuOpacityFinder.first).opacity, 0.0);
    expect(tester.widget<AnimatedOpacity>(arrowOpacityFinder.first).opacity, 1.0);

    // Tap top-right arrow -> dock slides back into view
    await tester.tap(find.byKey(const Key('hud_dock_expand_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));

    expect(tester.widget<AnimatedOpacity>(menuOpacityFinder.first).opacity, 1.0);
    expect(tester.widget<AnimatedOpacity>(arrowOpacityFinder.first).opacity, 0.0);

    // Dragging the joystick also collapses the top-right dock to the right
    final stickCenter = tester.getCenter(find.byType(VirtualThumbstick));
    final drag = await tester.startGesture(stickCenter);
    await drag.moveBy(const Offset(32, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    expect(tester.widget<AnimatedOpacity>(menuOpacityFinder.first).opacity, 0.0);
    await drag.up();
    await tester.pump();
  });

  test('saveProgress preserves exact mid-chapter progress across JSON round-trip', () {
    NetTraceAppState.instance.deleteSaveSlot(2);
    final ctrl = OroquietaCampaignController(enforceNpcQuestLoop: true);
    ctrl.questPhase = ChapterQuestPhase.inProgress;
    ctrl.straightCables = 4;
    ctrl.powerOnBsitServer();
    ctrl.patchBsitLanCables();
    // Intentionally leave BSIT-Server IP unconfigured to verify partial progress.
    ctrl.saveProgress(2);

    final saved = NetTraceAppState.instance.saveSlots[2]!;
    final decoded = CampaignSaveSlot.fromJson(
      jsonDecode(jsonEncode(saved.toJson())) as Map<String, dynamic>,
    );

    final restored = OroquietaCampaignController(
      initialSave: decoded,
      enforceNpcQuestLoop: true,
    );
    final steps = restored.currentChapterSteps();
    expect(restored.chapterIndex, 0);
    expect(restored.questPhase, ChapterQuestPhase.inProgress);
    expect(steps[0].completed, isTrue);
    expect(steps[1].completed, isTrue);
    expect(steps[2].completed, isFalse);
    expect(
      restored.topology.getDevice(restored.bsitServerId)!.poweredOn,
      isTrue,
    );
    expect(restored.straightCables, 2);
    ctrl.dispose();
    restored.dispose();
  });

  testWidgets('Workbench HINT button shows exact step-by-step CLI commands', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ctrl = OroquietaCampaignController();
    addTearDown(ctrl.dispose);
    ctrl.chapterIndex = 1; // Chapter 2: BSIT-SW1 banner + Core-R1 Gi0/0 CLI

    final steps = ctrl.currentChapterSteps();
    expect(steps[0].cliCommands, contains('banner motd #IT Dept Only#'));
    expect(
      steps[1].cliCommands,
      containsAllInOrder([
        'enable',
        'configure terminal',
        'interface gi0/0',
        'ip address 192.168.10.1 255.255.255.0',
        'no shutdown',
        'end',
      ]),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignRackWorkbenchScreen(
          controller: ctrl,
          rackId: 'bsit_rack',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('workbench_hint_btn')));
    await tester.pumpAndSettle();

    expect(find.text('TASK HINT'), findsOneWidget);
    expect(find.text('banner motd #IT Dept Only#'), findsOneWidget);
    expect(find.text('ip address 192.168.10.1 255.255.255.0'), findsOneWidget);
    expect(find.text('no shutdown'), findsOneWidget);
  });
}

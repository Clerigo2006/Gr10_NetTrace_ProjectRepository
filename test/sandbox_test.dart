import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/sandbox/device_inspector_modal.dart';
import 'package:nettrace_development/sandbox/ios_cli_engine.dart';
import 'package:nettrace_development/sandbox/network_engine.dart';
import 'package:nettrace_development/sandbox/sandbox_screen.dart';

void main() {
  test('Sample lab leases DHCP, resolves DNS, and routes across subnets', () {
    final topo = SandboxTopology();
    addTearDown(topo.dispose);

    final pc0 = topo.devices.firstWhere((d) => d.hostname == 'PC0');
    final pc1 = topo.devices.firstWhere((d) => d.hostname == 'PC1');

    // PC0 leased 192.168.10.50 from Server0 DHCP service
    expect(pc0.primaryNic?.ipAddress, '192.168.10.50');
    expect(pc0.defaultGateway, '192.168.10.1');
    expect(pc0.dnsServer, '192.168.10.2');

    // DNS resolves branch.lab -> 192.168.20.10
    final dns = topo.resolveDomain(pc0.id, 'branch.lab');
    expect(dns.success, isTrue);
    expect(dns.resolvedIp, '192.168.20.10');

    // Ping by domain name traverses PC0 -> Switch0 -> Router0 -> PC1
    IosCliEngine.executeHostPrompt(topo, pc0, 'ping branch.lab');
    expect(
      pc0.consoleOutput.any((line) => line.contains('0% loss')),
      isTrue,
    );

    // Simple PDU between PC0 and PC1 succeeds
    final pduSummary = topo.sendSimplePdu(pc0.id, pc1.id);
    expect(pduSummary, contains('SUCCESSFUL'));
  });

  test('Cisco IOS CLI configures Router DHCP pool, Static Route, and Switch VLANs', () {
    final topo = SandboxTopology();
    addTearDown(topo.dispose);
    topo.clearCanvas();

    final rtr = topo.addDevice(DeviceType.router2911, const Offset(200, 100));
    final sw = topo.addDevice(DeviceType.switch2960, const Offset(200, 220));
    final hostA = topo.addDevice(DeviceType.pc, const Offset(100, 320));
    final hostB = topo.addDevice(DeviceType.pc, const Offset(300, 320));

    topo.connectDevices(
      deviceAId: rtr.id,
      deviceBId: sw.id,
      requestedCable: CableType.auto,
      instantConverge: true,
    );
    topo.connectDevices(
      deviceAId: hostA.id,
      deviceBId: sw.id,
      requestedCable: CableType.auto,
      instantConverge: true,
    );
    topo.connectDevices(
      deviceAId: hostB.id,
      deviceBId: sw.id,
      requestedCable: CableType.auto,
      instantConverge: true,
    );

    // Configure Router via IOS CLI with IP + IOS DHCP Pool
    for (final cmd in [
      'en',
      'conf t',
      'hostname R1-CORE',
      'ip dhcp excluded-address 10.0.0.1',
      'ip dhcp pool STUDENTS',
      'network 10.0.0.0 255.255.255.0',
      'default-router 10.0.0.1',
      'exit',
      'int g0/0',
      'ip address 10.0.0.1 255.255.255.0',
      'no shut',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, rtr, cmd);
    }

    expect(rtr.hostname, 'R1-CORE');
    final dhcpMsg = topo.requestDhcp(hostA.id, silent: true);
    expect(dhcpMsg, contains('10.0.0.10'));

    // Put HostB's switch port (Fa0/3) into isolated VLAN 20 via Switch CLI
    hostB.primaryNic!
      ..ipAddress = '10.0.0.25'
      ..subnetMask = '255.255.255.0';
    for (final cmd in [
      'en',
      'conf t',
      'int f0/3',
      'switchport access vlan 20',
      'end',
    ]) {
      IosCliEngine.executeIos(topo, sw, cmd);
    }

    // HostA (VLAN 1) can no longer ping HostB (VLAN 20)
    final isolatedPing = topo.tracePacket(
      sourceDeviceId: hostA.id,
      targetIp: '10.0.0.25',
    );
    expect(isolatedPing.success, isFalse);
  });

  test('Hosts reach a printer through a hub and repeater', () {
    final topo = SandboxTopology();
    addTearDown(topo.dispose);
    topo.clearCanvas();
    final pc = topo.addDevice(DeviceType.pc, Offset.zero);
    final hub = topo.addDevice(DeviceType.hub, Offset.zero);
    final repeater = topo.addDevice(DeviceType.repeater, Offset.zero);
    final printer = topo.addDevice(DeviceType.printer, Offset.zero);
    final chain = [pc, hub, repeater, printer];
    for (var i = 1; i < chain.length; i++) {
      expect(topo.connectDevices(deviceAId: chain[i - 1].id,
          deviceBId: chain[i].id, requestedCable: CableType.auto), isNull);
    }
    pc.primaryNic!
      ..ipAddress = '10.0.0.1'
      ..subnetMask = '255.255.255.0';
    printer.primaryNic!
      ..ipAddress = '10.0.0.2'
      ..subnetMask = '255.255.255.0';
    IosCliEngine.executeHostPrompt(topo, pc, 'print 10.0.0.2');
    expect(printer.pagesPrinted, 1);
    expect(hub.macTable, isEmpty);
    repeater.poweredOn = false;
    IosCliEngine.executeHostPrompt(topo, pc, 'print 10.0.0.2');
    expect(printer.pagesPrinted, 1);
    expect(pc.consoleOutput.last, contains('timed out'));
  });

  test('Sample lab prints by name across the router and offers all switch ports', () {
    final topo = SandboxTopology();
    addTearDown(topo.dispose);
    final pc = topo.devices.firstWhere((d) => d.hostname == 'PC1');
    expect(topo.printTestPage(pc.id, 'printer.lab'), contains('Printer0'));
    expect(topo.printTestPage(pc.id, 'gateway.lab'), contains('No printer'));
    final sw = topo.devices.firstWhere((d) => d.type == DeviceType.switch2960);
    expect(sw.getPort('Fa0/24'), isNotNull);
    final branch = topo.addDevice(DeviceType.router1941, Offset.zero);
    expect(branch.ports.where((p) => !p.isConsole), hasLength(2));
    for (final command in ['en', 'conf t', 'int g0/1', 'ip address 10.1.0.1 255.255.255.0', 'no shut']) {
      IosCliEngine.executeIos(topo, branch, command);
    }
    expect(branch.getPort('g0/1')!.hasIp, isTrue);
    expect(branch.getPort('g0/1')!.adminUp, isTrue);
  });

  testWidgets('SandboxScreen renders sample topology and opens Device Inspector on mobile',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final topo = SandboxTopology();
    addTearDown(topo.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SandboxScreen(topology: topo),
      ),
    );
    await tester.pump();

    expect(find.text('Router0'), findsOneWidget);
    expect(find.text('Server0'), findsOneWidget);
    expect(find.text('PC0'), findsOneWidget);

    // Tap Server0 to inspect DHCP and DNS Services tab
    await tester.tap(find.text('Server0'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('SERVICES (DHCP/DNS)'), findsOneWidget);
    await tester.tap(find.text('SERVICES (DHCP/DNS)'));
    await tester.pump();
    expect(find.text('SERVER DHCP DAEMON'), findsOneWidget);
  });

  test('SandboxTopology toJson and loadFromJson round-trips custom devices, IPs, and links', () {
    final topo = SandboxTopology();
    addTearDown(topo.dispose);

    final initialDeviceCount = topo.devices.length;
    final initialLinkCount = topo.links.length;

    final customPc = topo.addDevice(DeviceType.pc, const Offset(420, 310));
    customPc.primaryNic!
      ..ipAddress = '192.168.50.10'
      ..subnetMask = '255.255.255.0';
    customPc.defaultGateway = '192.168.50.1';

    final customSwitch = topo.addDevice(DeviceType.switch2960, const Offset(280, 310));
    topo.connectDevices(
      deviceAId: customPc.id,
      deviceBId: customSwitch.id,
      requestedCable: CableType.auto,
      instantConverge: true,
    );

    final snapshot = topo.toJson();

    final restored = SandboxTopology();
    addTearDown(restored.dispose);
    restored.loadFromJson(snapshot);

    expect(restored.devices.length, initialDeviceCount + 2);
    expect(restored.links.length, initialLinkCount + 1);

    final restoredPc = restored.devices.firstWhere((d) => d.id == customPc.id);
    expect(restoredPc.hostname, customPc.hostname);
    expect(restoredPc.position, const Offset(420, 310));
    expect(restoredPc.primaryNic?.ipAddress, '192.168.50.10');
    expect(restoredPc.primaryNic?.subnetMask, '255.255.255.0');
    expect(restoredPc.defaultGateway, '192.168.50.1');

    expect(
      restored.links.any(
        (l) =>
            (l.deviceAId == customPc.id && l.deviceBId == customSwitch.id) ||
            (l.deviceAId == customSwitch.id && l.deviceBId == customPc.id),
      ),
      isTrue,
    );
  });

  testWidgets('DeviceInspectorModal shows per-step hints and partial CLI shortcut chips',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final topo = SandboxTopology();
    addTearDown(topo.dispose);
    final router = topo.devices.firstWhere((d) => d.type == DeviceType.router2911);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showDeviceInspectorModal(
                context: context,
                topology: topo,
                device: router,
                conceptClue: 'Assign gateway IPs on router interfaces.',
                taskSteps: const [
                  DeviceTaskStepHint(
                    description: 'Configure G0/0 IP address',
                    hint: 'Use int <port>, ip address <ip> <mask>, and no shut.',
                    completed: false,
                  ),
                ],
              ),
              child: const Text('INSPECT'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('INSPECT'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('IOS CLI'));
    await tester.pump();

    expect(find.textContaining('STEP 1/1: Configure G0/0 IP address'), findsOneWidget);
    expect(find.text('TAB'), findsOneWidget);
    expect(find.text('en'), findsOneWidget);
    expect(find.text('show'), findsOneWidget);

    await tester.tap(find.text('en'));
    await tester.pump();
    expect(router.draftIosCommand, 'en');

    await tester.tap(find.byKey(const Key('inspector_hint_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('TASK HINT'), findsOneWidget);
    expect(find.text('Use int <port>, ip address <ip> <mask>, and no shut.'), findsOneWidget);
  });
}

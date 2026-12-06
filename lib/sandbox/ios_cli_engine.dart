import 'package:nettrace_development/sandbox/network_engine.dart';

/// Cisco IOS CLI and PC/Server Desktop Command Prompt interpreter.
class IosCliEngine {
  static String promptFor(NetworkDevice device) {
    final h = device.hostname;
    switch (device.cliMode) {
      case IosCliMode.userExec:
        return '$h>';
      case IosCliMode.privExec:
        return '$h#';
      case IosCliMode.globalConfig:
        return '$h(config)#';
      case IosCliMode.interfaceConfig:
        return '$h(config-if)#';
      case IosCliMode.dhcpConfig:
        return '$h(dhcp-config)#';
      case IosCliMode.vlanConfig:
        return '$h(config-vlan)#';
      case IosCliMode.ospfConfig:
        return '$h(config-router)#';
    }
  }

  static String tabComplete(NetworkDevice device, String partial) {
    final trimmed = partial.trimLeft();
    if (trimmed.isEmpty) return partial;
    final parts = trimmed.split(RegExp(r'\s+'));
    final last = parts.last.toLowerCase();

    final List<String> candidates;
    switch (device.cliMode) {
      case IosCliMode.userExec:
        candidates = ['enable', 'ping', 'show', 'exit'];
        break;
      case IosCliMode.privExec:
        candidates = [
          'configure terminal',
          'show ip interface brief',
          'show running-config',
          'show ip route',
          'show ip ospf neighbor',
          'show ip dhcp binding',
          'show access-lists',
          'show ip nat translations',
          'show vlan brief',
          'show mac address-table',
          'show interfaces trunk',
          'show port-security',
          'show spanning-tree',
          'show etherchannel summary',
          'show ipv6 interface brief',
          'show wlan summary',
          'show cdp neighbors',
          'show arp',
          'ping',
          'write memory',
          'disable',
        ];
        break;
      case IosCliMode.globalConfig:
        candidates = [
          'hostname',
          'banner motd',
          'interface',
          'ip route',
          'ipv6 unicast-routing',
          'ip dhcp pool',
          'ip dhcp excluded-address',
          'router ospf',
          'access-list',
          'ip nat inside source list',
          'wlan',
          'enable secret',
          'vlan',
          'spanning-tree mode rapid-pvst',
          'exit',
          'end',
        ];
        break;
      case IosCliMode.interfaceConfig:
        candidates = [
          'ip address',
          'ipv6 address',
          'ip helper-address',
          'ip access-group',
          'ip nat inside',
          'ip nat outside',
          'no shutdown',
          'shutdown',
          'channel-group',
          'switchport mode access',
          'switchport mode trunk',
          'switchport access vlan',
          'switchport trunk native vlan',
          'switchport port-security',
          'exit',
          'end',
        ];
        break;
      case IosCliMode.dhcpConfig:
        candidates = ['network', 'default-router', 'dns-server', 'exit', 'end'];
        break;
      case IosCliMode.vlanConfig:
        candidates = ['name', 'exit', 'end'];
        break;
      case IosCliMode.ospfConfig:
        candidates = ['router-id', 'network', 'passive-interface', 'exit', 'end'];
        break;
    }

    // Complete full line first, then last token
    final lowerFull = trimmed.toLowerCase();
    for (final c in candidates) {
      if (c.startsWith(lowerFull)) {
        return '$c ';
      }
    }
    for (final port in device.ports) {
      if (port.name.toLowerCase().startsWith(last)) {
        parts[parts.length - 1] = port.name;
        return '${parts.join(' ')} ';
      }
    }
    return partial;
  }

  static void executeIos(
    SandboxTopology topology,
    NetworkDevice device,
    String rawLine, {
    void Function(bool)? onPingResult,
  }) {
    final prompt = promptFor(device);
    final line = rawLine.trim();
    device.iosLog.add('$prompt $line');

    if (line.isEmpty) {
      topology.notifyConfigChanged();
      return;
    }
    device.iosCommandHistory.add(line);

    if (!device.poweredOn) {
      device.iosLog.add('% Device power is off.');
      topology.notifyConfigChanged();
      return;
    }

    // Support `do <exec command>` from config modes
    if (device.cliMode != IosCliMode.userExec &&
        device.cliMode != IosCliMode.privExec &&
        line.toLowerCase().startsWith('do ')) {
      final subCmd = line.substring(3).trim();
      _runExecCommand(topology, device, subCmd, privileged: true, onPingResult: onPingResult);
      topology.notifyConfigChanged();
      return;
    }

    switch (device.cliMode) {
      case IosCliMode.userExec:
        _handleUserExec(topology, device, line, onPingResult);
        break;
      case IosCliMode.privExec:
        _runExecCommand(topology, device, line, privileged: true, onPingResult: onPingResult);
        break;
      case IosCliMode.globalConfig:
        _handleGlobalConfig(topology, device, line);
        break;
      case IosCliMode.interfaceConfig:
        _handleInterfaceConfig(topology, device, line);
        break;
      case IosCliMode.dhcpConfig:
        _handleDhcpConfig(topology, device, line);
        break;
      case IosCliMode.vlanConfig:
        _handleVlanConfig(topology, device, line);
        break;
      case IosCliMode.ospfConfig:
        _handleOspfConfig(topology, device, line);
        break;
    }

    if (device.iosLog.length > 180) {
      device.iosLog.removeRange(0, device.iosLog.length - 180);
    }
    topology.notifyConfigChanged();
  }

  static void _handleUserExec(
    SandboxTopology topology,
    NetworkDevice device,
    String line,
    void Function(bool)? onPingResult,
  ) {
    final lower = line.toLowerCase();
    if (lower == '?' || lower == 'help') {
      device.iosLog.addAll([
        'Exec commands:',
        '  enable   Turn on privileged commands',
        '  ping     Send echo messages',
        '  show     Show running system information',
        '  exit     Reset to user prompt',
      ]);
      return;
    }
    if ('enable'.startsWith(lower) && lower.length >= 2) {
      device.cliMode = IosCliMode.privExec;
      return;
    }
    _runExecCommand(topology, device, line, privileged: false, onPingResult: onPingResult);
  }

  static void _runExecCommand(
    SandboxTopology topology,
    NetworkDevice device,
    String line, {
    required bool privileged,
    void Function(bool)? onPingResult,
  }) {
    final tokens = line.split(RegExp(r'\s+'));
    final cmd = tokens[0].toLowerCase();

    if (cmd == '?' || cmd == 'help') {
      device.iosLog.addAll([
        'Commands:',
        if (privileged) '  configure terminal       Enter configuration mode',
        '  show ip interface brief  Summary of IP port status',
        if (device.type.isRouter) ...[
          '  show ip route            IPv4 routing table',
          '  show ip ospf neighbor    OSPF neighbor adjacencies',
          '  show ip dhcp binding     Active DHCP leases',
          '  show access-lists        Configured ACL rules',
          '  show ip nat translations Active PAT translations',
          '  show arp                 ARP cache entries',
        ],
        if (device.type == DeviceType.switch2960) ...[
          '  show vlan brief          VLAN port assignments',
          '  show interfaces trunk    Active 802.1Q trunks',
          '  show port-security       Port security limits',
          '  show spanning-tree       STP bridge status',
          '  show mac address-table   Learned MAC table',
        ],
        '  show cdp neighbors       Connected neighbor devices',
        if (privileged) '  show running-config      Current configuration',
        '  ping <ip>                Send ICMP echo requests',
        if (privileged) '  disable                  Return to user EXEC',
      ]);
      return;
    }

    if (privileged &&
        'configure'.startsWith(cmd) &&
        cmd.length >= 4 &&
        (tokens.length == 1 || 'terminal'.startsWith(tokens[1].toLowerCase()))) {
      device.cliMode = IosCliMode.globalConfig;
      device.iosLog.add('Enter configuration commands, one per line. End with CNTL/Z.');
      return;
    }

    if (privileged && (cmd == 'disable' || cmd == 'exit')) {
      device.cliMode = IosCliMode.userExec;
      return;
    }

    if (privileged &&
        (cmd == 'wr' ||
            'write'.startsWith(cmd) ||
            line.toLowerCase().startsWith('copy run'))) {
      device.iosLog.add('Building configuration...\n[OK]');
      return;
    }

    if (cmd == 'ping') {
      if (tokens.length < 2) {
        onPingResult?.call(false);
        device.iosLog.add('% Incomplete command. Usage: ping <ip>');
        return;
      }
      final target = tokens[1];
      final res = topology.tracePacket(
        sourceDeviceId: device.id,
        targetIp: target,
        animate: true,
      );
      onPingResult?.call(res.success);
      device.iosLog.add('Type escape sequence to abort.');
      device.iosLog.add('Sending 5, 100-byte ICMP Echos to $target, timeout is 2 seconds:');
      device.iosLog.add(res.success ? '!!!!!' : '.....');
      device.iosLog.add(
        res.success
            ? 'Success rate is 100 percent (5/5), round-trip avg ${res.rttMs} ms'
            : 'Success rate is 0 percent (0/5) (${res.message})',
      );
      return;
    }

    if ('show'.startsWith(cmd) && cmd.length >= 2) {
      _handleShow(device, topology, tokens.sublist(1), privileged: privileged);
      return;
    }

    device.iosLog.add('% Invalid input detected: "$line"');
  }

  static void _handleShow(
    NetworkDevice device,
    SandboxTopology topology,
    List<String> args, {
    required bool privileged,
  }) {
    final joined = args.join(' ').toLowerCase();

    if (joined.startsWith('ip int')) {
      device.iosLog.add(
        'Interface              IP-Address      OK? Method Status                Protocol',
      );
      for (final p in device.ports) {
        if (p.isConsole) continue;
        final link = p.connectedLinkId != null
            ? topology.links
                .cast<NetworkLink?>()
                .firstWhere((l) => l?.id == p.connectedLinkId, orElse: () => null)
            : null;
        final upUp = link != null && topology.isDataLinkOperational(link);
        final status = !p.adminUp ? 'administratively down' : (upUp ? 'up' : 'down');
        final proto = upUp ? 'up' : 'down';
        final ipCol = (p.hasIp ? p.ipAddress : 'unassigned').padRight(15);
        device.iosLog.add(
          '${p.name.padRight(22)} $ipCol YES manual ${status.padRight(21)} $proto',
        );
      }
      return;
    }

    if (joined.startsWith('run')) {
      if (!privileged) {
        device.iosLog.add('% Invalid input (requires enable mode).');
        return;
      }
      device.iosLog.add('Building configuration...');
      device.iosLog.add('!');
      device.iosLog.add('hostname ${device.hostname}');
      for (final ex in device.dhcpExcluded) {
        device.iosLog.add('ip dhcp excluded-address $ex');
      }
      for (final pool in device.dhcpPools.values) {
        device.iosLog.add('!');
        device.iosLog.add('ip dhcp pool ${pool.name}');
        device.iosLog.add(' network ${pool.network} ${pool.mask}');
        if (pool.defaultGateway.isNotEmpty) {
          device.iosLog.add(' default-router ${pool.defaultGateway}');
        }
        if (pool.dnsServer.isNotEmpty) {
          device.iosLog.add(' dns-server ${pool.dnsServer}');
        }
      }
      if (device.type == DeviceType.switch2960) {
        for (final entry in device.vlans.entries) {
          if (entry.key == 1) continue;
          device.iosLog.add('!');
          device.iosLog.add('vlan ${entry.key}');
          device.iosLog.add(' name ${entry.value}');
        }
      }
      for (final p in device.ports) {
        if (p.isConsole) continue;
        device.iosLog.add('!');
        device.iosLog.add('interface ${p.name}');
        if (p.hasIp) {
          device.iosLog.add(' ip address ${p.ipAddress} ${p.subnetMask}');
        }
        if (device.type == DeviceType.switch2960) {
          if (p.mode == PortMode.trunk) {
            device.iosLog.add(' switchport mode trunk');
          } else if (p.accessVlan != 1) {
            device.iosLog.add(' switchport mode access');
            device.iosLog.add(' switchport access vlan ${p.accessVlan}');
          }
        }
        if (!p.adminUp) {
          device.iosLog.add(' shutdown');
        }
      }
      for (final r in device.staticRoutes) {
        device.iosLog.add('ip route ${r.network} ${r.mask} ${r.nextHop}');
      }
      device.iosLog.add('end');
      return;
    }

    if (joined.startsWith('ip route') && device.type.isRouter) {
      device.iosLog.add('Codes: C - connected, L - local, S - static, * - candidate default');
      device.iosLog.add('');
      for (final p in device.ports) {
        if (p.isConsole || !p.adminUp || !p.hasIp) continue;
        final plen = Ipv4Utils.prefixLength(p.subnetMask);
        final net = Ipv4Utils.fromInt(Ipv4Utils.networkInt(p.ipAddress, p.subnetMask));
        device.iosLog.add('C    $net/$plen is directly connected, ${p.name}');
        device.iosLog.add('L    ${p.ipAddress}/32 is directly connected, ${p.name}');
      }
      for (final r in device.staticRoutes) {
        final isDef = r.network == '0.0.0.0' && r.mask == '0.0.0.0';
        final plen = isDef ? 0 : Ipv4Utils.prefixLength(r.mask);
        final code = isDef ? 'S*  ' : 'S   ';
        device.iosLog.add('$code ${r.network}/$plen [1/0] via ${r.nextHop}');
      }
      return;
    }

    if (joined.startsWith('ip dhcp bind')) {
      device.iosLog.add('IP address       Client-ID/Hardware address   Type');
      for (final pool in device.dhcpPools.values) {
        for (final entry in pool.leases.entries) {
          device.iosLog.add('${entry.value.padRight(16)} ${entry.key.padRight(28)} Automatic');
        }
      }
      return;
    }

    if (joined.startsWith('arp') || joined.startsWith('ip arp')) {
      device.iosLog.add('Protocol  Address          Hardware Addr   Type');
      for (final e in device.arpTable.entries) {
        device.iosLog.add('Internet  ${e.key.padRight(16)} ${e.value.padRight(15)} ARPA');
      }
      return;
    }

    if (joined.startsWith('vlan') && device.type == DeviceType.switch2960) {
      device.iosLog.add('VLAN Name                             Status    Ports');
      device.iosLog.add('---- -------------------------------- --------- -------------------------------');
      for (final entry in device.vlans.entries) {
        final assigned = device.ports
            .where((p) => !p.isConsole && p.mode == PortMode.access && p.accessVlan == entry.key)
            .map((p) => p.shortName)
            .join(', ');
        device.iosLog.add(
          '${entry.key.toString().padRight(4)} ${entry.value.padRight(32)} active    $assigned',
        );
      }
      return;
    }

    if (joined.startsWith('int') &&
        joined.contains('trunk') &&
        device.type == DeviceType.switch2960) {
      device.iosLog.add('Port        Mode         Encapsulation  Status        Native vlan');
      for (final p in device.ports) {
        if (p.mode == PortMode.trunk) {
          device.iosLog.add(
            '${p.shortName.padRight(11)} on           802.1q         trunking      ${p.nativeVlan}',
          );
        }
      }
      return;
    }

    if (joined.startsWith('ip ospf') && device.type.isRouter) {
      if (joined.contains('int')) {
        for (final p in device.ports) {
          if (p.isConsole || !p.hasIp) continue;
          final passive = device.ospfPassiveInterfaces.contains(p.name);
          device.iosLog.add(
            '${p.name} is ${p.adminUp ? 'up' : 'down'}, IP ${p.ipAddress}, ${passive ? 'Passive' : 'Active'}',
          );
        }
        return;
      }
      device.iosLog.add('Neighbor ID     Pri   State           Dead Time   Address         Interface');
      for (final (nbr, localPort, nbrIp) in topology.ospfNeighborsFor(device)) {
        final rid = nbr.ospfRouterId.isNotEmpty ? nbr.ospfRouterId : nbrIp;
        device.iosLog.add(
          '${rid.padRight(15)} 1     FULL/DR         00:00:36    ${nbrIp.padRight(15)} ${localPort.shortName}',
        );
      }
      return;
    }

    if (joined.startsWith('access') && device.type.isRouter) {
      for (final r in device.aclRules) {
        final action = r.permit ? 'permit' : 'deny';
        device.iosLog.add(
          'ACL ${r.listId}: $action ${r.protocol} ${r.srcIp} ${r.srcWildcard} -> ${r.dstIp} ${r.dstWildcard}',
        );
      }
      return;
    }

    if (joined.contains('nat') && device.type.isRouter) {
      device.iosLog.add('Pro Inside global      Inside local       Outside local      Outside global');
      if (device.natOverloadEnabled) {
        final outIp = device.getPort(device.natOutsideInterface)?.ipAddress ?? 'WAN';
        device.iosLog.add('icmp $outIp:1024    192.168.x.x:1024   203.177.12.1:1024  203.177.12.1:1024');
      }
      return;
    }

    if (joined.startsWith('port-sec') && device.type == DeviceType.switch2960) {
      device.iosLog.add('Secure Port  MaxSecureAddr  SecurityViolation  Status');
      for (final p in device.ports) {
        if (!p.portSecurityEnabled) continue;
        device.iosLog.add(
          '${p.shortName.padRight(12)} ${p.portSecurityMaxMac.toString().padRight(14)} ${p.portSecurityViolation.padRight(18)} Secure-up',
        );
      }
      return;
    }

    if (joined.startsWith('span') && device.type == DeviceType.switch2960) {
      final mode = device.rapidPvstEnabled ? 'rstp' : 'ieee';
      device.iosLog.add('VLAN0001 Spanning tree enabled protocol $mode (Priority ${device.stpPriority})');
      return;
    }

    if (joined.startsWith('ether')) {
      device.iosLog.add('Group  Port-channel  Protocol    Ports');
      final grouped = <int, List<String>>{};
      for (final p in device.ports) {
        if (p.channelGroup != null) {
          grouped.putIfAbsent(p.channelGroup!, () => []).add(p.shortName);
        }
      }
      for (final entry in grouped.entries) {
        device.iosLog.add(
          '${entry.key.toString().padRight(6)} Po${entry.key}(SU)        LACP        ${entry.value.join(', ')}',
        );
      }
      return;
    }

    if (joined.startsWith('ipv6')) {
      for (final p in device.ports) {
        if (p.isConsole) continue;
        final status = p.adminUp ? 'up' : 'administratively down';
        final addr = p.ipv6Address.isNotEmpty ? p.ipv6Address : '[unassigned]';
        device.iosLog.add('${p.name} is $status, IPv6 $addr');
      }
      return;
    }

    if (joined.startsWith('wlan') || joined.startsWith('wifi')) {
      final status = device.wirelessWlanEnabled ? 'Enabled' : 'Disabled';
      final ssid = device.wirelessSsid.isNotEmpty ? device.wirelessSsid : '(none)';
      final sec = device.wirelessSecurityMode.isNotEmpty
          ? device.wirelessSecurityMode
          : 'OPEN';
      device.iosLog.add('WLAN Status: $status | SSID: $ssid | Security: $sec');
      return;
    }

    if (joined.startsWith('cdp')) {
      device.iosLog.add('Device ID        Local Intrfce     Platform    Port ID');
      for (final p in device.ports) {
        if (p.connectedLinkId == null) continue;
        final link = topology.links
            .cast<NetworkLink?>()
            .firstWhere((l) => l?.id == p.connectedLinkId, orElse: () => null);
        if (link == null) continue;
        final peerId = link.deviceAId == device.id ? link.deviceBId : link.deviceAId;
        final peerPort = link.deviceAId == device.id ? link.portBName : link.portAName;
        final peer = topology.getDevice(peerId);
        if (peer == null) continue;
        device.iosLog.add(
          '${peer.hostname.padRight(16)} ${p.shortName.padRight(17)} ${peer.type.modelLabel.padRight(11)} $peerPort',
        );
      }
      return;
    }

    if (joined.startsWith('mac')) {
      device.iosLog.add('          Mac Address Table');
      device.iosLog.add('Vlan    Mac Address       Type        Ports');
      device.iosLog.add('----    -----------       --------    -----');
      for (final entry in device.macTable.entries) {
        final split = entry.key.split(':');
        final vlanStr = split.first.padRight(7);
        final macStr = split.last.padRight(17);
        final shortPort = device.getPort(entry.value)?.shortName ?? entry.value;
        device.iosLog.add('$vlanStr $macStr DYNAMIC     $shortPort');
      }
      return;
    }

    device.iosLog.add('% Unrecognized show command: "show $joined"');
  }

  static void _handleGlobalConfig(
    SandboxTopology topology,
    NetworkDevice device,
    String line,
  ) {
    final tokens = line.split(RegExp(r'\s+'));
    final cmd = tokens[0].toLowerCase();

    if (cmd == '?' || cmd == 'help') {
      device.iosLog.addAll([
        'Configuration commands:',
        '  hostname <name>                    Set system network name',
        '  enable secret <pw>                 Encrypt privileged EXEC password',
        '  interface <port>                   Select an interface (e.g. int g0/0)',
        if (device.type.isRouter) ...[
          '  ip route <net> <mask> <nexthop>    Add static IPv4 route',
          '  router ospf <id>                   Enable Single-Area OSPFv2',
          '  access-list <id> permit|deny ...   Add IPv4 access rule',
          '  ip nat inside source list ...      Configure PAT overload',
          '  ip dhcp pool <name>                Configure IOS DHCP pool',
          '  ip dhcp excluded-address <ip>      Exclude IP from DHCP leases',
        ],
        if (device.type == DeviceType.switch2960) ...[
          '  vlan <2-4094>                      Create or enter VLAN config',
          '  spanning-tree mode rapid-pvst      Enable Rapid PVST+ loop protection',
        ],
        '  exit / end                         Leave config mode',
      ]);
      return;
    }

    if (cmd == 'exit' || cmd == 'end') {
      device.cliMode = IosCliMode.privExec;
      return;
    }

    if (cmd == 'hostname' && tokens.length >= 2) {
      device.hostname = tokens[1];
      return;
    }

    if (cmd == 'banner' && tokens.length >= 3 && tokens[1].toLowerCase() == 'motd') {
      device.bannerMotd = tokens.sublist(2).join(' ').replaceAll('#', '').trim();
      return;
    }

    if (cmd == 'ipv6' &&
        tokens.length >= 2 &&
        tokens[1].toLowerCase().startsWith('unicast')) {
      device.ipv6RoutingEnabled = true;
      return;
    }

    if ((cmd == 'wlan' || cmd == 'wifi') && tokens.length >= 2) {
      final ssid = tokens[1].toLowerCase() == 'ssid' && tokens.length >= 3
          ? tokens[2]
          : tokens[1];
      device.wirelessSsid = ssid;
      device.wirelessWlanEnabled = true;
      final lower = line.toLowerCase();
      device.wirelessSecurityMode =
          lower.contains('wpa3') ? 'WPA3' : (lower.contains('open') ? 'OPEN' : 'WPA2-PSK');
      return;
    }

    if (cmd == 'enable' && tokens.length >= 3 && tokens[1].toLowerCase() == 'secret') {
      device.enableSecret = tokens[2];
      return;
    }

    if (cmd == 'service' ||
        (cmd == 'ip' &&
            tokens.length >= 2 &&
            (tokens[1].toLowerCase().startsWith('domain') ||
                tokens[1].toLowerCase() == 'ssh')) ||
        cmd == 'crypto' ||
        cmd == 'username' ||
        cmd == 'line') {
      final low = line.toLowerCase();
      if (low.contains('ssh') || (cmd == 'crypto' && low.contains('rsa'))) {
        device.sshEnabled = true;
      }
      return;
    }

    if (cmd == 'transport' && line.toLowerCase().contains('ssh')) {
      device.sshEnabled = true;
      return;
    }

    if (device.type.isRouter &&
        cmd == 'router' &&
        tokens.length >= 3 &&
        tokens[1].toLowerCase() == 'ospf') {
      final pid = int.tryParse(tokens[2]);
      if (pid == null || pid < 1 || pid > 65535) {
        device.iosLog.add('% Invalid OSPF process ID.');
        return;
      }
      device.ospfProcessId = pid;
      device.activeOspfProcessId = pid;
      device.cliMode = IosCliMode.ospfConfig;
      return;
    }

    if (device.type.isRouter &&
        cmd == 'access-list' &&
        tokens.length >= 4) {
      final listId = tokens[1];
      final actionWord = tokens[2].toLowerCase();
      if (actionWord != 'permit' && actionWord != 'deny') {
        device.iosLog.add('% Specify permit or deny.');
        return;
      }
      final permit = actionWord == 'permit';
      int idx = 3;
      String proto = 'ip';
      if (tokens[idx].toLowerCase() == 'ip' ||
          tokens[idx].toLowerCase() == 'tcp' ||
          tokens[idx].toLowerCase() == 'udp' ||
          tokens[idx].toLowerCase() == 'icmp') {
        proto = tokens[idx].toLowerCase();
        idx++;
      }
      (String, String, int)? parseEndpoint(int start) {
        if (start >= tokens.length) return null;
        final t = tokens[start].toLowerCase();
        if (t == 'any') return ('any', '255.255.255.255', start + 1);
        if (t == 'host' && start + 1 < tokens.length) {
          return (tokens[start + 1], '0.0.0.0', start + 2);
        }
        if (start + 1 < tokens.length && Ipv4Utils.isValidIp(tokens[start + 1])) {
          return (tokens[start], tokens[start + 1], start + 2);
        }
        return (tokens[start], '0.0.0.0', start + 1);
      }

      final srcParsed = parseEndpoint(idx);
      if (srcParsed == null) {
        device.iosLog.add('% Incomplete access-list rule.');
        return;
      }
      final dstParsed = parseEndpoint(srcParsed.$3) ?? ('any', '255.255.255.255', srcParsed.$3);
      device.aclRules.add(
        AclRule(
          listId: listId,
          permit: permit,
          protocol: proto,
          srcIp: srcParsed.$1,
          srcWildcard: srcParsed.$2,
          dstIp: dstParsed.$1,
          dstWildcard: dstParsed.$2,
        ),
      );
      return;
    }

    if (device.type.isRouter &&
        cmd == 'ip' &&
        tokens.length >= 8 &&
        tokens[1].toLowerCase() == 'nat' &&
        tokens[2].toLowerCase() == 'inside') {
      final listIdx = tokens.indexOf('list');
      final intfIdx = tokens.indexOf('interface');
      if (listIdx != -1 && listIdx + 1 < tokens.length && intfIdx != -1 && intfIdx + 1 < tokens.length) {
        final outPort = device.getPort(tokens[intfIdx + 1]);
        device.natSourceAcl = tokens[listIdx + 1];
        device.natOutsideInterface = outPort?.name ?? tokens[intfIdx + 1];
        device.natOverloadEnabled = true;
        return;
      }
    }

    if (device.type == DeviceType.switch2960 && cmd == 'spanning-tree') {
      final lowerAll = line.toLowerCase();
      if (lowerAll.contains('rapid-pvst')) {
        device.rapidPvstEnabled = true;
        return;
      }
      final prioIdx = tokens.indexOf('priority');
      if (prioIdx != -1 && prioIdx + 1 < tokens.length) {
        final prio = int.tryParse(tokens[prioIdx + 1]);
        if (prio != null) {
          device.stpPriority = prio;
          return;
        }
      }
    }

    if ('interface'.startsWith(cmd) && cmd.length >= 3 && tokens.length >= 2) {
      final portQuery = tokens.sublist(1).join('');
      final port = device.getPort(portQuery);
      if (port == null || port.isConsole) {
        device.iosLog.add('% Invalid interface "$portQuery"');
        return;
      }
      device.activeInterfaceName = port.name;
      device.cliMode = IosCliMode.interfaceConfig;
      return;
    }

    if (device.type.isRouter && cmd == 'ip' && tokens.length >= 2) {
      final sub = tokens[1].toLowerCase();
      if (sub == 'route' && tokens.length >= 5) {
        final net = tokens[2];
        final mask = tokens[3];
        final nh = tokens[4];
        if (!Ipv4Utils.isValidIp(net) ||
            !(mask == '0.0.0.0' || Ipv4Utils.isValidMask(mask)) ||
            !Ipv4Utils.isValidIp(nh)) {
          device.iosLog.add('% Invalid IP or mask in static route.');
          return;
        }
        device.staticRoutes.removeWhere((r) => r.network == net && r.mask == mask);
        device.staticRoutes.add(StaticRoute(network: net, mask: mask, nextHop: nh));
        return;
      }
      if (sub == 'dhcp' && tokens.length >= 4) {
        final dsub = tokens[2].toLowerCase();
        if (dsub == 'pool') {
          final poolName = tokens[3];
          device.dhcpPools.putIfAbsent(poolName, () => DhcpPool(name: poolName));
          device.activeDhcpPoolName = poolName;
          device.cliMode = IosCliMode.dhcpConfig;
          return;
        }
        if (dsub.startsWith('excluded')) {
          final ip = tokens[3];
          if (Ipv4Utils.isValidIp(ip)) {
            device.dhcpExcluded.add(ip);
          } else {
            device.iosLog.add('% Invalid IPv4 address.');
          }
          return;
        }
      }
    }

    if (cmd == 'no' && tokens.length >= 6 && tokens[1].toLowerCase() == 'ip' && tokens[2].toLowerCase() == 'route') {
      device.staticRoutes.removeWhere(
        (r) => r.network == tokens[3] && r.mask == tokens[4] && r.nextHop == tokens[5],
      );
      return;
    }

    if (device.type == DeviceType.switch2960 && cmd == 'vlan' && tokens.length >= 2) {
      final vid = int.tryParse(tokens[1]);
      if (vid == null || vid < 1 || vid > 4094) {
        device.iosLog.add('% Invalid VLAN ID (1-4094).');
        return;
      }
      device.vlans.putIfAbsent(vid, () => 'VLAN${vid.toString().padLeft(4, '0')}');
      device.activeVlanId = vid;
      device.cliMode = IosCliMode.vlanConfig;
      return;
    }

    if (device.type == DeviceType.switch2960 &&
        cmd == 'no' &&
        tokens.length >= 3 &&
        tokens[1].toLowerCase() == 'vlan') {
      final vid = int.tryParse(tokens[2]);
      if (vid != null && vid != 1) {
        device.vlans.remove(vid);
      }
      return;
    }

    device.iosLog.add('% Invalid configuration command: "$line"');
  }

  static void _handleInterfaceConfig(
    SandboxTopology topology,
    NetworkDevice device,
    String line,
  ) {
    final port = device.activeInterfaceName != null
        ? device.getPort(device.activeInterfaceName!)
        : null;
    if (port == null) {
      device.cliMode = IosCliMode.globalConfig;
      return;
    }

    final tokens = line.split(RegExp(r'\s+'));
    final cmd = tokens[0].toLowerCase();

    if (cmd == '?' || cmd == 'help') {
      device.iosLog.addAll([
        'Interface commands (${port.name}):',
        if (device.type.isRouter) ...[
          '  ip address <ip> <mask>          Assign IPv4 address and mask',
          '  ip helper-address <ip>          Relay DHCP broadcasts to server',
          '  ip access-group <id> in|out     Apply ACL filter on interface',
          '  ip nat inside|outside           Mark NAT role for PAT overload',
        ],
        if (device.type == DeviceType.switch2960) ...[
          '  switchport mode access|trunk    Set Layer 2 port mode',
          '  switchport access vlan <id>     Assign port to VLAN',
          '  switchport trunk native vlan N  Set untagged trunk native VLAN',
          '  switchport port-security        Enable port MAC security',
        ],
        '  no shutdown / shutdown          Enable or disable interface',
        '  exit / end                      Leave interface config',
      ]);
      return;
    }

    if (cmd == 'exit') {
      device.activeInterfaceName = null;
      device.cliMode = IosCliMode.globalConfig;
      return;
    }
    if (cmd == 'end') {
      device.activeInterfaceName = null;
      device.cliMode = IosCliMode.privExec;
      return;
    }

    // Allow jumping straight to another interface (`int g0/1`)
    if ('interface'.startsWith(cmd) && cmd.length >= 3 && tokens.length >= 2) {
      final nextPort = device.getPort(tokens.sublist(1).join(''));
      if (nextPort != null && !nextPort.isConsole) {
        device.activeInterfaceName = nextPort.name;
      } else {
        device.iosLog.add('% Invalid interface.');
      }
      return;
    }

    if (cmd == 'router' || cmd == 'access-list') {
      device.activeInterfaceName = null;
      device.cliMode = IosCliMode.globalConfig;
      _handleGlobalConfig(topology, device, line);
      return;
    }

    if (cmd == 'no' && tokens.length >= 2) {
      final sub = tokens[1].toLowerCase();
      if ('shutdown'.startsWith(sub) && sub.length >= 4) {
        port.adminUp = true;
        device.iosLog.add('%LINK-5-CHANGED: Interface ${port.name}, changed state to up');
        return;
      }
      if (sub == 'ip' && tokens.length >= 3 && 'address'.startsWith(tokens[2].toLowerCase())) {
        port.ipAddress = '';
        port.subnetMask = '';
        return;
      }
    }

    if ('shutdown'.startsWith(cmd) && cmd.length >= 4) {
      port.adminUp = false;
      device.iosLog.add(
        '%LINK-5-CHANGED: Interface ${port.name}, changed state to administratively down',
      );
      return;
    }

    if (cmd == 'ip' && tokens.length >= 3) {
      final sub = tokens[1].toLowerCase();
      if ('address'.startsWith(sub) && tokens.length >= 4) {
        final ip = tokens[2];
        final mask = tokens[3];
        if (!Ipv4Utils.isValidIp(ip) || !Ipv4Utils.isValidMask(mask)) {
          device.iosLog.add('% Bad IP address or subnet mask.');
          return;
        }
        port.ipAddress = ip;
        port.subnetMask = mask;
        return;
      }
      if (sub == 'helper-address' && Ipv4Utils.isValidIp(tokens[2])) {
        port.helperAddress = tokens[2];
        return;
      }
      if (sub == 'access-group' && tokens.length >= 4) {
        final dir = tokens[3].toLowerCase();
        if (dir == 'in') {
          port.inboundAcl = tokens[2];
          return;
        }
        if (dir == 'out') {
          port.outboundAcl = tokens[2];
          return;
        }
      }
      if (sub == 'nat' &&
          (tokens[2].toLowerCase() == 'inside' ||
              tokens[2].toLowerCase() == 'outside')) {
        port.natDirection = tokens[2].toLowerCase();
        return;
      }
    }

    if (cmd == 'ipv6' &&
        tokens.length >= 3 &&
        tokens[1].toLowerCase() == 'address') {
      port.ipv6Address = tokens.sublist(2).join(' ');
      return;
    }

    if (device.type == DeviceType.switch2960 &&
        cmd == 'channel-group' &&
        tokens.length >= 2) {
      final gid = int.tryParse(tokens[1]);
      if (gid == null || gid < 1 || gid > 12) {
        device.iosLog.add('% Invalid channel-group ID.');
        return;
      }
      port.channelGroup = gid;
      final mIdx = tokens.indexOf('mode');
      port.channelMode =
          (mIdx != -1 && mIdx + 1 < tokens.length) ? tokens[mIdx + 1].toLowerCase() : 'active';
      return;
    }

    if (device.type == DeviceType.switch2960 &&
        'switchport'.startsWith(cmd) &&
        cmd.length >= 2 &&
        tokens.length >= 2) {
      final sub = tokens[1].toLowerCase();
      if (sub == 'mode' && tokens.length >= 3) {
        final modeArg = tokens[2].toLowerCase();
        if (modeArg == 'trunk') {
          port.mode = PortMode.trunk;
          return;
        }
        if (modeArg == 'access') {
          port.mode = PortMode.access;
          return;
        }
      }
      if (sub == 'trunk' &&
          tokens.length >= 5 &&
          tokens[2].toLowerCase() == 'native' &&
          tokens[3].toLowerCase() == 'vlan') {
        final nv = int.tryParse(tokens[4]);
        if (nv != null && nv >= 1 && nv <= 4094) {
          port.nativeVlan = nv;
          return;
        }
      }
      if (sub == 'port-security') {
        port.portSecurityEnabled = true;
        if (tokens.length >= 4 && tokens[2].toLowerCase() == 'maximum') {
          port.portSecurityMaxMac = int.tryParse(tokens[3]) ?? 1;
        } else if (tokens.length >= 4 &&
            tokens[2].toLowerCase() == 'mac-address' &&
            tokens[3].toLowerCase() == 'sticky') {
          port.portSecuritySticky = true;
        } else if (tokens.length >= 4 && tokens[2].toLowerCase() == 'violation') {
          port.portSecurityViolation = tokens[3].toLowerCase();
        }
        return;
      }
      if (sub == 'access' &&
          tokens.length >= 4 &&
          tokens[2].toLowerCase() == 'vlan') {
        final vid = int.tryParse(tokens[3]);
        if (vid == null || vid < 1 || vid > 4094) {
          device.iosLog.add('% Invalid VLAN ID.');
          return;
        }
        if (!device.vlans.containsKey(vid)) {
          device.vlans[vid] = 'VLAN${vid.toString().padLeft(4, '0')}';
          device.iosLog.add('% Access VLAN does not exist. Creating vlan $vid');
        }
        port.mode = PortMode.access;
        port.accessVlan = vid;
        return;
      }
    }

    device.iosLog.add('% Invalid interface command: "$line"');
  }

  static void _handleOspfConfig(
    SandboxTopology topology,
    NetworkDevice device,
    String line,
  ) {
    final tokens = line.split(RegExp(r'\s+'));
    final cmd = tokens[0].toLowerCase();

    if (cmd == '?' || cmd == 'help') {
      device.iosLog.addAll([
        'OSPF Router commands:',
        '  router-id <ip>                    Set unique OSPF Router ID',
        '  network <ip> <wildcard> area <id> Advertise interface subnet in Area',
        '  passive-interface <port>          Suppress OSPF hellos on LAN port',
        '  exit / end                        Leave OSPF config mode',
      ]);
      return;
    }
    if (cmd == 'exit') {
      device.activeOspfProcessId = null;
      device.cliMode = IosCliMode.globalConfig;
      return;
    }
    if (cmd == 'end') {
      device.activeOspfProcessId = null;
      device.cliMode = IosCliMode.privExec;
      return;
    }
    if (cmd == 'router-id' && tokens.length >= 2 && Ipv4Utils.isValidIp(tokens[1])) {
      device.ospfRouterId = tokens[1];
      return;
    }
    if (cmd == 'network' &&
        tokens.length >= 5 &&
        tokens[3].toLowerCase() == 'area' &&
        Ipv4Utils.isValidIp(tokens[1]) &&
        Ipv4Utils.isValidIp(tokens[2])) {
      final area = int.tryParse(tokens[4]) ?? 0;
      device.ospfNetworks.add(
        OspfNetwork(network: tokens[1], wildcard: tokens[2], area: area),
      );
      return;
    }
    if (cmd == 'passive-interface' && tokens.length >= 2) {
      final p = device.getPort(tokens.sublist(1).join(''));
      if (p != null) {
        device.ospfPassiveInterfaces.add(p.name);
      } else {
        device.iosLog.add('% Invalid interface.');
      }
      return;
    }

    device.activeOspfProcessId = null;
    device.cliMode = IosCliMode.globalConfig;
    _handleGlobalConfig(topology, device, line);
  }

  static void _handleDhcpConfig(
    SandboxTopology topology,
    NetworkDevice device,
    String line,
  ) {
    final pool = device.activeDhcpPoolName != null
        ? device.dhcpPools[device.activeDhcpPoolName!]
        : null;
    if (pool == null) {
      device.cliMode = IosCliMode.globalConfig;
      return;
    }

    final tokens = line.split(RegExp(r'\s+'));
    final cmd = tokens[0].toLowerCase();

    if (cmd == '?' || cmd == 'help') {
      device.iosLog.addAll([
        'DHCP Pool commands (${pool.name}):',
        '  network <network-ip> <subnet-mask>',
        '  default-router <gateway-ip>',
        '  dns-server <dns-ip>',
        '  exit / end',
      ]);
      return;
    }
    if (cmd == 'exit') {
      device.activeDhcpPoolName = null;
      device.cliMode = IosCliMode.globalConfig;
      return;
    }
    if (cmd == 'end') {
      device.activeDhcpPoolName = null;
      device.cliMode = IosCliMode.privExec;
      return;
    }
    if (cmd == 'network' && tokens.length >= 3) {
      if (Ipv4Utils.isValidIp(tokens[1]) && Ipv4Utils.isValidMask(tokens[2])) {
        pool.network = tokens[1];
        pool.mask = tokens[2];
      } else {
        device.iosLog.add('% Invalid network or mask.');
      }
      return;
    }
    if (cmd.startsWith('default') && tokens.length >= 2) {
      if (Ipv4Utils.isValidIp(tokens[1])) {
        pool.defaultGateway = tokens[1];
      } else {
        device.iosLog.add('% Invalid default-router IP.');
      }
      return;
    }
    if (cmd.startsWith('dns') && tokens.length >= 2) {
      if (Ipv4Utils.isValidIp(tokens[1])) {
        pool.dnsServer = tokens[1];
      } else {
        device.iosLog.add('% Invalid dns-server IP.');
      }
      return;
    }

    // Allow jumping to global config commands (`int`, `ip`, `vlan`, `hostname`) like real Cisco IOS
    device.activeDhcpPoolName = null;
    device.cliMode = IosCliMode.globalConfig;
    _handleGlobalConfig(topology, device, line);
  }

  static void _handleVlanConfig(
    SandboxTopology topology,
    NetworkDevice device,
    String line,
  ) {
    final vid = device.activeVlanId;
    if (vid == null) {
      device.cliMode = IosCliMode.globalConfig;
      return;
    }
    final tokens = line.split(RegExp(r'\s+'));
    final cmd = tokens[0].toLowerCase();

    if (cmd == '?' || cmd == 'help') {
      device.iosLog.addAll([
        'VLAN $vid commands:',
        '  name <vlan-name>   Set descriptive name',
        '  exit / end         Leave VLAN mode',
      ]);
      return;
    }
    if (cmd == 'exit') {
      device.activeVlanId = null;
      device.cliMode = IosCliMode.globalConfig;
      return;
    }
    if (cmd == 'end') {
      device.activeVlanId = null;
      device.cliMode = IosCliMode.privExec;
      return;
    }
    if (cmd == 'name' && tokens.length >= 2) {
      device.vlans[vid] = tokens[1];
      return;
    }

    // Allow jumping directly to another `vlan <id>` or `int <port>` like real Catalyst IOS
    device.activeVlanId = null;
    device.cliMode = IosCliMode.globalConfig;
    _handleGlobalConfig(topology, device, line);
  }

  // -------------------------------------------------------------------------
  // PC / Laptop / Server Desktop Command Prompt (`C:\>`)
  // -------------------------------------------------------------------------
  static void executeHostPrompt(
    SandboxTopology topology,
    NetworkDevice host,
    String rawLine, {
    void Function(String targetIp)? onSuccessfulPing,
    void Function(bool)? onPingResult,
  }
  ) {
    final line = rawLine.trim();
    host.consoleOutput.add('C:\\> $line');
    if (line.isEmpty) {
      topology.notifyConfigChanged();
      return;
    }
    host.commandHistory.add(line);

    if (!host.poweredOn) {
      host.consoleOutput.add('System is powered off.');
      topology.notifyConfigChanged();
      return;
    }

    final tokens = line.split(RegExp(r'\s+'));
    final cmd = tokens[0].toLowerCase();

    if (cmd == 'cls' || cmd == 'clear') {
      host.consoleOutput.clear();
      topology.notifyConfigChanged();
      return;
    }

    if (cmd == 'help' || cmd == '?') {
      host.consoleOutput.addAll([
        'Supported Commands:',
        '  ipconfig [/all | /renew | /release]',
        '  ping <ip_or_domain>',
        '  tracert <ip_or_domain>',
        '  nslookup <domain>',
        '  print <printer_ip_or_name>',
        '  arp -a | arp -d',
        '  cls',
      ]);
      topology.notifyConfigChanged();
      return;
    }

    if (cmd == 'print') {
      host.consoleOutput.add(tokens.length == 2
          ? topology.printTestPage(host.id, tokens[1])
          : 'Usage: print <printer_ip_or_name>');
      topology.notifyConfigChanged();
      return;
    }

    if (cmd == 'ipconfig') {
      final nic = host.primaryNic;
      final sub = tokens.length >= 2 ? tokens[1].toLowerCase() : '';
      if (sub == '/renew') {
        final msg = topology.requestDhcp(host.id);
        host.consoleOutput.add(msg);
      } else if (sub == '/release') {
        nic?.ipAddress = '';
        nic?.subnetMask = '';
        host.defaultGateway = '';
        host.consoleOutput.add('IPv4 address released.');
        topology.notifyConfigChanged();
        return;
      }

      final ip = (nic != null && nic.hasIp) ? nic.ipAddress : '0.0.0.0';
      final mask = (nic != null && nic.hasIp) ? nic.subnetMask : '0.0.0.0';
      final gw = host.defaultGateway.isNotEmpty ? host.defaultGateway : '0.0.0.0';
      host.consoleOutput.addAll([
        'FastEthernet0 Connection:',
        if (sub == '/all') '   Physical Address................: ${nic?.macAddress ?? ''}',
        if (sub == '/all') '   DHCP Enabled....................: ${host.useDhcp ? 'Yes' : 'No'}',
        '   IPv4 Address....................: $ip',
        '   Subnet Mask.....................: $mask',
        '   Default Gateway.................: $gw',
        if (sub == '/all')
          '   DNS Servers.....................: ${host.dnsServer.isNotEmpty ? host.dnsServer : '0.0.0.0'}',
      ]);
      topology.notifyConfigChanged();
      return;
    }

    if (cmd == 'arp') {
      if (tokens.length >= 2 && tokens[1].toLowerCase() == '-d') {
        host.arpTable.clear();
        host.consoleOutput.add('ARP cache cleared.');
      } else {
        if (host.arpTable.isEmpty) {
          host.consoleOutput.add('No ARP Entries Found.');
        } else {
          host.consoleOutput.add('  Internet Address      Physical Address      Type');
          for (final e in host.arpTable.entries) {
            host.consoleOutput.add('  ${e.key.padRight(21)} ${e.value.padRight(21)} dynamic');
          }
        }
      }
      topology.notifyConfigChanged();
      return;
    }

    if (cmd == 'nslookup') {
      if (tokens.length < 2) {
        host.consoleOutput.add('Usage: nslookup <domain>');
        topology.notifyConfigChanged();
        return;
      }
      final domain = tokens[1];
      host.consoleOutput.add(
        'Server:  ${host.dnsServer.isNotEmpty ? host.dnsServer : 'Unconfigured'}',
      );
      final dnsRes = topology.resolveDomain(host.id, domain);
      if (dnsRes.success && dnsRes.resolvedIp != null) {
        host.consoleOutput.add('Name:    $domain');
        host.consoleOutput.add('Address: ${dnsRes.resolvedIp}');
      } else {
        host.consoleOutput.add('*** ${dnsRes.message}');
      }
      topology.notifyConfigChanged();
      return;
    }

    if (cmd == 'ping') {
      if (tokens.length < 2) {
        onPingResult?.call(false);
        host.consoleOutput.add('Usage: ping <ip_or_domain>');
        topology.notifyConfigChanged();
        return;
      }
      final targetArg = tokens[1];
      final dnsRes = topology.resolveDomain(host.id, targetArg);
      if (!dnsRes.success || dnsRes.resolvedIp == null) {
        onPingResult?.call(false);
        host.consoleOutput.add(dnsRes.message);
        topology.notifyConfigChanged();
        return;
      }
      final resolvedIp = dnsRes.resolvedIp!;
      final label = targetArg == resolvedIp ? resolvedIp : '$targetArg [$resolvedIp]';
      host.consoleOutput.add('Pinging $label with 32 bytes of data:');
      final trace = topology.tracePacket(
        sourceDeviceId: host.id,
        targetIp: resolvedIp,
        animate: true,
        protocol: 'ICMP',
      );
      onPingResult?.call(trace.success);
      if (trace.success) onSuccessfulPing?.call(resolvedIp);
      for (int i = 0; i < 4; i++) {
        host.consoleOutput.add('  ${trace.message}');
      }
      host.consoleOutput.add(
        trace.success
            ? 'Packets: Sent = 4, Received = 4, Lost = 0 (0% loss)'
            : 'Packets: Sent = 4, Received = 0, Lost = 4 (100% loss)',
      );
      topology.notifyConfigChanged();
      return;
    }

    if (cmd == 'tracert') {
      if (tokens.length < 2) {
        host.consoleOutput.add('Usage: tracert <ip_or_domain>');
        topology.notifyConfigChanged();
        return;
      }
      final targetArg = tokens[1];
      final dnsRes = topology.resolveDomain(host.id, targetArg);
      if (!dnsRes.success || dnsRes.resolvedIp == null) {
        host.consoleOutput.add(dnsRes.message);
        topology.notifyConfigChanged();
        return;
      }
      final resolvedIp = dnsRes.resolvedIp!;
      host.consoleOutput.add('Tracing route to $targetArg [$resolvedIp] over 16 hops:');
      final trace = topology.tracePacket(
        sourceDeviceId: host.id,
        targetIp: resolvedIp,
        animate: true,
        protocol: 'ICMP',
      );
      for (int i = 1; i < trace.hops.length; i++) {
        final hop = trace.hops[i];
        host.consoleOutput.add('  $i    ${i * 2} ms    ${hop.ipLabel} (${hop.hostname})');
      }
      if (!trace.success) {
        host.consoleOutput.add('  *    Request timed out. (${trace.message})');
      } else {
        host.consoleOutput.add('Trace complete.');
      }
      topology.notifyConfigChanged();
      return;
    }

    host.consoleOutput.add('"$cmd" is not recognized as an internal or external command.');
    topology.notifyConfigChanged();
  }
}

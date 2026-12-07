import 'dart:async';
import 'package:flutter/material.dart';

enum DeviceType {
  router2911,
  router1941,
  hub,
  repeater,
  printer,
  switch2960,
  pc,
  laptop,
  server,
}

extension DeviceTypeInfo on DeviceType {
  String get modelLabel {
    switch (this) {
      case DeviceType.router2911:
        return '2911';
      case DeviceType.router1941:
        return '1941';
      case DeviceType.hub:
        return 'Ethernet hub';
      case DeviceType.repeater:
        return 'Ethernet repeater';
      case DeviceType.printer:
        return 'Network printer';
      case DeviceType.switch2960:
        return '2960-24TT';
      case DeviceType.pc:
        return 'PC-PT';
      case DeviceType.laptop:
        return 'Laptop-PT';
      case DeviceType.server:
        return 'Server-PT';
    }
  }

  String get defaultPrefix {
    switch (this) {
      case DeviceType.router2911:
        return 'Router';
      case DeviceType.router1941:
        return 'BranchRouter';
      case DeviceType.hub:
        return 'Hub';
      case DeviceType.repeater:
        return 'Repeater';
      case DeviceType.printer:
        return 'Printer';
      case DeviceType.switch2960:
        return 'Switch';
      case DeviceType.pc:
        return 'PC';
      case DeviceType.laptop:
        return 'Laptop';
      case DeviceType.server:
        return 'Server';
    }
  }

  String get assetPath {
    switch (this) {
      case DeviceType.router2911:
        return 'assets/sandbox/router_2911.png';
      case DeviceType.router1941:
        return 'assets/sandbox/router_2911.png';
      case DeviceType.hub:
        return 'assets/sandbox/hub.png';
      case DeviceType.repeater:
        return 'assets/sandbox/repeater.png';
      case DeviceType.printer:
        return 'assets/sandbox/printer.png';
      case DeviceType.switch2960:
        return 'assets/sandbox/switch_2960.png';
      case DeviceType.pc:
        return 'assets/sandbox/pc_desktop.png';
      case DeviceType.laptop:
        return 'assets/sandbox/laptop.png';
      case DeviceType.server:
        return 'assets/sandbox/server_pt.png';
    }
  }

  /// MDI devices transmit on pins 1,2 (Router, PC, Laptop, Server).
  /// Switches are MDI-X (transmit on 3,6).
  bool get isRepeatingDevice => this == DeviceType.hub || this == DeviceType.repeater;

  bool get isRouter => this == DeviceType.router2911 || this == DeviceType.router1941;

  bool get isMdi => this != DeviceType.switch2960 && !isRepeatingDevice;

  bool get isEndDevice =>
      this == DeviceType.pc ||
      this == DeviceType.laptop ||
      this == DeviceType.server || this == DeviceType.printer;

  bool get hasIosCli =>
      isRouter || this == DeviceType.switch2960;
}

enum CableType {
  auto,
  straightThrough,
  crossOver,
  console,
}

extension CableTypeInfo on CableType {
  String get label {
    switch (this) {
      case CableType.auto:
        return 'Auto';
      case CableType.straightThrough:
        return 'Straight';
      case CableType.crossOver:
        return 'Cross-Over';
      case CableType.console:
        return 'Console';
    }
  }

  String get assetPath {
    switch (this) {
      case CableType.auto:
        return 'assets/sandbox/cable_auto.png';
      case CableType.straightThrough:
        return 'assets/sandbox/cable_straight.png';
      case CableType.crossOver:
        return 'assets/sandbox/cable_cross.png';
      case CableType.console:
        return 'assets/sandbox/cable_console.png';
    }
  }
}

enum PortMode {
  routed,
  access,
  trunk,
  console,
}

enum LinkLedState {
  greenUp,
  amberConverging,
  redDown,
  consoleCyan,
}

enum IosCliMode {
  userExec,
  privExec,
  globalConfig,
  interfaceConfig,
  dhcpConfig,
  vlanConfig,
  ospfConfig,
}

/// IPv4 address and subnet mask bit math utilities.
class Ipv4Utils {
  static int? toInt(String ip) {
    final parts = ip.trim().split('.');
    if (parts.length != 4) return null;
    int value = 0;
    for (final part in parts) {
      final octet = int.tryParse(part);
      if (octet == null || octet < 0 || octet > 255) return null;
      value = ((value << 8) | octet) >>> 0;
    }
    return value;
  }

  static String fromInt(int value) {
    final v = value >>> 0;
    return '${(v >> 24) & 0xFF}.${(v >> 16) & 0xFF}.${(v >> 8) & 0xFF}.${v & 0xFF}';
  }

  static bool isValidIp(String ip) => toInt(ip) != null;

  static bool isValidMask(String mask) {
    final m = toInt(mask);
    if (m == null || m == 0) return false;
    final inverted = (~m) & 0xFFFFFFFF;
    return ((inverted + 1) & inverted) == 0;
  }

  static int prefixLength(String mask) {
    final m = toInt(mask);
    if (m == null) return 0;
    int count = 0;
    for (int bit = 31; bit >= 0; bit--) {
      if ((m & (1 << bit)) != 0) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }

  static bool inSameSubnet(String ipA, String ipB, String mask) {
    final a = toInt(ipA);
    final b = toInt(ipB);
    final m = toInt(mask);
    if (a == null || b == null || m == null) return false;
    return ((a & m) >>> 0) == ((b & m) >>> 0);
  }

  static int networkInt(String ip, String mask) {
    final a = toInt(ip) ?? 0;
    final m = toInt(mask) ?? 0;
    return (a & m) >>> 0;
  }

  static int broadcastInt(String ip, String mask) {
    final net = networkInt(ip, mask);
    final m = toInt(mask) ?? 0xFFFFFFFF;
    final hostMask = (~m) & 0xFFFFFFFF;
    return (net | hostMask) >>> 0;
  }
}

class NetworkPort {
  NetworkPort({
    required this.name,
    required this.shortName,
    required this.macAddress,
    required this.mode,
    this.adminUp = true,
    this.ipAddress = '',
    this.subnetMask = '',
    this.accessVlan = 1,
    this.connectedLinkId,
  });

  final String name;
  final String shortName;
  final String macAddress;
  PortMode mode;
  bool adminUp;
  String ipAddress;
  String subnetMask;
  int accessVlan;
  int nativeVlan = 1;
  int? channelGroup;
  String channelMode = '';
  String ipv6Address = '';
  bool portSecurityEnabled = false;
  int portSecurityMaxMac = 1;
  bool portSecuritySticky = false;
  String portSecurityViolation = 'shutdown';
  String helperAddress = '';
  String natDirection = '';
  String? inboundAcl;
  String? outboundAcl;
  String? connectedLinkId;

  bool get isConsole => mode == PortMode.console || name == 'RS232';
  bool get hasIp =>
      Ipv4Utils.isValidIp(ipAddress) && Ipv4Utils.isValidMask(subnetMask);
}

class OspfNetwork {
  OspfNetwork({
    required this.network,
    required this.wildcard,
    required this.area,
  });

  final String network;
  final String wildcard;
  final int area;
}

class AclRule {
  AclRule({
    required this.listId,
    required this.permit,
    required this.protocol,
    required this.srcIp,
    required this.srcWildcard,
    required this.dstIp,
    required this.dstWildcard,
  });

  final String listId;
  final bool permit;
  final String protocol;
  final String srcIp;
  final String srcWildcard;
  final String dstIp;
  final String dstWildcard;
}

class StaticRoute {
  StaticRoute({
    required this.network,
    required this.mask,
    required this.nextHop,
  });

  final String network;
  final String mask;
  final String nextHop;
}

class DhcpPool {
  DhcpPool({
    required this.name,
    this.network = '192.168.1.0',
    this.mask = '255.255.255.0',
    this.defaultGateway = '',
    this.dnsServer = '',
    this.startIp = '',
    this.maxUsers = 50,
  });

  String name;
  String network;
  String mask;
  String defaultGateway;
  String dnsServer;
  String startIp;
  int maxUsers;
  final Map<String, String> leases = {}; // macAddress -> ipAddress
}

class DnsRecord {
  DnsRecord({
    required this.domain,
    required this.ipAddress,
  });

  String domain;
  String ipAddress;
}

class NetworkDevice {
  NetworkDevice({
    required this.id,
    required this.type,
    required this.hostname,
    required this.position,
    required this.ports,
  });

  final String id;
  final DeviceType type;
  String hostname;
  Offset position;
  bool poweredOn = true;
  final List<NetworkPort> ports;

  // End-device L3 settings
  bool useDhcp = false;
  String defaultGateway = '';
  String dnsServer = '';
  final Map<String, String> arpTable = {}; // IP -> MAC
  final List<String> commandHistory = [];
  final List<String> consoleOutput = [];

  // Switch settings
  final Map<int, String> vlans = {1: 'default'};
  final Map<String, String> macTable = {}; // 'vlan:mac' -> portName
  String managementIp = '';
  String managementMask = '';
  bool rapidPvstEnabled = false;
  int stpPriority = 32768;

  // Router settings
  final List<StaticRoute> staticRoutes = [];
  final Map<String, DhcpPool> dhcpPools = {};
  final Set<String> dhcpExcluded = {};
  int? ospfProcessId;
  String ospfRouterId = '';
  final List<OspfNetwork> ospfNetworks = [];
  final Set<String> ospfPassiveInterfaces = {};
  final List<AclRule> aclRules = [];
  bool natOverloadEnabled = false;
  String natSourceAcl = '';
  String natOutsideInterface = '';
  bool sshEnabled = false;
  String enableSecret = '';
  String bannerMotd = '';
  bool ipv6RoutingEnabled = false;
  bool wirelessWlanEnabled = false;
  String wirelessSsid = '';
  String wirelessSecurityMode = '';

  // Server-PT Services
  bool dhcpServiceEnabled = false;
  final DhcpPool serverDhcpPool = DhcpPool(
    name: 'serverPool',
    network: '192.168.10.0',
    mask: '255.255.255.0',
    defaultGateway: '192.168.10.1',
    dnsServer: '192.168.10.2',
    startIp: '192.168.10.50',
    maxUsers: 50,
  );
  bool dnsServiceEnabled = false;
  final List<DnsRecord> dnsRecords = [];

  // IOS CLI state
  IosCliMode cliMode = IosCliMode.userExec;
  String? activeInterfaceName;
  String? activeDhcpPoolName;
  int? activeVlanId;
  int? activeOspfProcessId;
  final List<String> iosLog = [];
  final List<String> iosCommandHistory = [];

  // Unsaved overlay/CLI input drafts preserved across modal closes
  int lastInspectorTab = 0;
  String draftIosCommand = '';
  String draftHostCommand = '';
  String? draftHostname;
  String? draftStaticIp;
  String? draftStaticMask;
  String? draftStaticGw;
  String? draftStaticDns;
  String draftDnsDomain = '';
  String draftDnsRecordIp = '';

  NetworkPort? getPort(String portName) {
    final query = portName.trim().toLowerCase();
    for (final port in ports) {
      if (port.name.toLowerCase() == query ||
          port.shortName.toLowerCase() == query) {
        return port;
      }
    }
    // Match Cisco shorthand like 'g0/0', 'gi0/0', 'f0/1', 'fa0/1', 'fa0'
    for (final port in ports) {
      final lower = port.name.toLowerCase();
      if (query.startsWith('g') && lower.startsWith('gigabitethernet')) {
        final suffix = query.replaceFirst(RegExp(r'^g[a-z]*'), '');
        if (lower.endsWith(suffix)) return port;
      }
      if (query.startsWith('f') && lower.startsWith('fastethernet')) {
        final suffix = query.replaceFirst(RegExp(r'^f[a-z]*'), '');
        if (lower.endsWith(suffix)) return port;
      }
    }
    return null;
  }

  NetworkPort? get primaryNic => getPort('FastEthernet0');

  int pagesPrinted = 0;

  String get primaryIpSummary {
    if (type.isRepeatingDevice) return '${ports.length} Ethernet ports';
    if (type.isEndDevice) {
      final nic = primaryNic;
      if (nic != null && nic.hasIp) {
        return '${nic.ipAddress}/${Ipv4Utils.prefixLength(nic.subnetMask)}';
      }
      return useDhcp ? 'DHCP' : 'Unassigned';
    }
    if (type.isRouter) {
      for (final p in ports) {
        if (p.adminUp && p.hasIp) {
          return '${p.shortName}: ${p.ipAddress}';
        }
      }
      return 'Ports down';
    }
    if (type == DeviceType.switch2960) {
      final customVlans = vlans.length - 1;
      return customVlans > 0 ? 'VLANs: ${vlans.length}' : '24-Port L2';
    }
    return '';
  }
}

class NetworkLink {
  NetworkLink({
    required this.id,
    required this.cableType,
    required this.deviceAId,
    required this.portAName,
    required this.deviceBId,
    required this.portBName,
    this.converged = true,
  });

  final String id;
  final CableType cableType;
  final String deviceAId;
  final String portAName;
  final String deviceBId;
  final String portBName;
  bool converged;
}

class TraceHop {
  const TraceHop({
    required this.deviceId,
    required this.hostname,
    required this.ipLabel,
  });

  final String deviceId;
  final String hostname;
  final String ipLabel;
}

class TraceResult {
  const TraceResult({
    required this.success,
    required this.hops,
    required this.message,
    this.resolvedIp,
    this.rttMs = 4,
  });

  final bool success;
  final List<TraceHop> hops;
  final String message;
  final String? resolvedIp;
  final int rttMs;
}

class AnimatedPdu {
  const AnimatedPdu({
    required this.id,
    required this.devicePath,
    required this.success,
    required this.protocol,
  });

  final String id;
  final List<String> devicePath;
  final bool success;
  final String protocol;
}

class _L2Endpoint {
  const _L2Endpoint({
    required this.device,
    required this.port,
    required this.pathDeviceIds,
  });

  final NetworkDevice device;
  final NetworkPort port;
  final List<String> pathDeviceIds;
}

/// Complete Packet Tracer topology and L2/L3/DHCP/DNS simulation controller.
class SandboxTopology extends ChangeNotifier {
  SandboxTopology() {
    loadSampleLab();
  }

  final Map<String, NetworkDevice> _devices = {};
  final Map<String, NetworkLink> _links = {};
  final List<String> eventLog = [];
  AnimatedPdu? activePdu;

  int _idSeed = 1;
  int _macSeed = 1;
  final Map<DeviceType, int> _nameCounters = {};
  final List<Timer> _convergenceTimers = [];

  List<NetworkDevice> get devices => _devices.values.toList(growable: false);
  List<NetworkLink> get links => _links.values.toList(growable: false);

  NetworkDevice? getDevice(String id) => _devices[id];

  @override
  void dispose() {
    for (final timer in _convergenceTimers) {
      timer.cancel();
    }
    super.dispose();
  }

  String _nextMac() {
    final n = _macSeed++;
    final hi = ((n >> 8) & 0xFF).toRadixString(16).padLeft(2, '0');
    final lo = (n & 0xFF).toRadixString(16).padLeft(2, '0');
    return '0001.42a0.$hi$lo';
  }

  void _logEvent(String entry) {
    eventLog.insert(0, entry);
    if (eventLog.length > 24) {
      eventLog.removeLast();
    }
  }

  NetworkDevice addDevice(DeviceType type, Offset position) {
    final count = _nameCounters[type] ?? 0;
    _nameCounters[type] = count + 1;
    final id = 'dev_${_idSeed++}';
    final hostname = '${type.defaultPrefix}$count';

    final List<NetworkPort> ports = [];
    switch (type) {
      case DeviceType.hub:
      case DeviceType.repeater:
        final count = type == DeviceType.hub ? 8 : 2;
        for (int i = 1; i <= count; i++) {
          ports.add(NetworkPort(name: 'Ethernet$i', shortName: 'Eth$i',
              macAddress: '', mode: PortMode.access));
        }
        break;
      case DeviceType.router1941:
      case DeviceType.router2911:
        ports.addAll([
          for (int i = 0; i < (type == DeviceType.router1941 ? 2 : 4); i++)
            NetworkPort(
              name: 'GigabitEthernet0/$i',
              shortName: 'Gi0/$i',
              macAddress: _nextMac(),
              mode: PortMode.routed,
              adminUp: false,
            ),
          NetworkPort(
            name: 'Console0',
            shortName: 'Con0',
            macAddress: '0000.0000.0000',
            mode: PortMode.console,
            adminUp: true,
          ),
        ]);
        break;
      case DeviceType.switch2960:
        for (int i = 1; i <= 24; i++) {
          ports.add(
            NetworkPort(
              name: 'FastEthernet0/$i',
              shortName: 'Fa0/$i',
              macAddress: _nextMac(),
              mode: PortMode.access,
              adminUp: true,
            ),
          );
        }
        for (int i = 1; i <= 2; i++) {
          ports.add(
            NetworkPort(
              name: 'GigabitEthernet0/$i',
              shortName: 'Gi0/$i',
              macAddress: _nextMac(),
              mode: PortMode.access,
              adminUp: true,
            ),
          );
        }
        ports.add(
          NetworkPort(
            name: 'Console0',
            shortName: 'Con0',
            macAddress: '0000.0000.0000',
            mode: PortMode.console,
            adminUp: true,
          ),
        );
        break;
      case DeviceType.pc:
      case DeviceType.laptop:
        ports.addAll([
          NetworkPort(
            name: 'FastEthernet0',
            shortName: 'Fa0',
            macAddress: _nextMac(),
            mode: PortMode.routed,
            adminUp: true,
          ),
          NetworkPort(
            name: 'RS232',
            shortName: 'RS232',
            macAddress: '0000.0000.0000',
            mode: PortMode.console,
            adminUp: true,
          ),
        ]);
        break;
      case DeviceType.printer:
      case DeviceType.server:
        ports.add(
          NetworkPort(
            name: 'FastEthernet0',
            shortName: 'Fa0',
            macAddress: _nextMac(),
            mode: PortMode.routed,
            adminUp: true,
          ),
        );
        break;
    }

    final device = NetworkDevice(
      id: id,
      type: type,
      hostname: hostname,
      position: position,
      ports: ports,
    );
    if (device.type.hasIosCli) {
      device.iosLog.addAll([
        'Cisco IOS Software, ${device.type.modelLabel} Software, Version 15.4(3)M',
        'Press RETURN to get started.',
        '',
      ]);
    }
    _devices[id] = device;
    notifyListeners();
    return device;
  }

  void moveDevice(String deviceId, Offset newPosition) {
    final device = _devices[deviceId];
    if (device == null) return;
    device.position = Offset(
      newPosition.dx.clamp(40.0, 1960.0),
      newPosition.dy.clamp(40.0, 1160.0),
    );
    notifyListeners();
  }

  void removeDevice(String deviceId) {
    final device = _devices.remove(deviceId);
    if (device == null) return;
    final attachedIds = _links.values
        .where((l) => l.deviceAId == deviceId || l.deviceBId == deviceId)
        .map((l) => l.id)
        .toList();
    for (final linkId in attachedIds) {
      removeLink(linkId, notify: false);
    }
    _logEvent('Removed ${device.hostname}');
    notifyListeners();
  }

  void removeLink(String linkId, {bool notify = true}) {
    final link = _links.remove(linkId);
    if (link == null) return;
    _devices[link.deviceAId]?.getPort(link.portAName)?.connectedLinkId = null;
    _devices[link.deviceBId]?.getPort(link.portBName)?.connectedLinkId = null;
    if (notify) notifyListeners();
  }

  void clearCanvas() {
    for (final t in _convergenceTimers) {
      t.cancel();
    }
    _convergenceTimers.clear();
    _devices.clear();
    _links.clear();
    _nameCounters.clear();
    activePdu = null;
    eventLog.clear();
    _logEvent('Cleared workspace');
    notifyListeners();
  }

  /// Fast-forwards STP port convergence on all switch links (+30s button).
  void fastForwardTime() {
    for (final link in _links.values) {
      link.converged = true;
    }
    // Renew DHCP on any waiting DHCP clients
    for (final dev in _devices.values) {
      if (dev.type.isEndDevice && dev.useDhcp && !(dev.primaryNic?.hasIp ?? false)) {
        requestDhcp(dev.id, silent: true);
      }
    }
    _logEvent('Fast-forwarded STP convergence (+30s)');
    notifyListeners();
  }

  /// Connects two ports or auto-selects cable and free ports when `CableType.auto` is used.
  String? connectDevices({
    required String deviceAId,
    required String deviceBId,
    required CableType requestedCable,
    String? portAName,
    String? portBName,
    bool instantConverge = false,
  }) {
    if (deviceAId == deviceBId) {
      return 'Select two distinct devices.';
    }
    final devA = _devices[deviceAId];
    final devB = _devices[deviceBId];
    if (devA == null || devB == null) return 'Device missing.';

    CableType finalCable = requestedCable;
    NetworkPort? portA = portAName != null ? devA.getPort(portAName) : null;
    NetworkPort? portB = portBName != null ? devB.getPort(portBName) : null;

    if (requestedCable == CableType.auto) {
      portA ??= devA.ports.cast<NetworkPort?>().firstWhere(
            (p) => p != null && !p.isConsole && p.connectedLinkId == null,
            orElse: () => null,
          );
      portB ??= devB.ports.cast<NetworkPort?>().firstWhere(
            (p) => p != null && !p.isConsole && p.connectedLinkId == null,
            orElse: () => null,
          );
      if (portA == null) return '${devA.hostname} has no free Ethernet port.';
      if (portB == null) return '${devB.hostname} has no free Ethernet port.';

      finalCable = (devA.type.isMdi == devB.type.isMdi)
          ? CableType.crossOver
          : CableType.straightThrough;
    } else {
      if (portA == null || portB == null) {
        return 'Select a free port on each device.';
      }
      if (portA.connectedLinkId != null || portB.connectedLinkId != null) {
        return 'Port already has a cable attached.';
      }
      if (finalCable == CableType.console) {
        final validConsolePair = (portA.name == 'RS232' && portB.name == 'Console0') ||
            (portA.name == 'Console0' && portB.name == 'RS232');
        if (!validConsolePair) {
          return 'Console cable requires RS232 on PC/Laptop and Console0 on Router/Switch.';
        }
      } else if (portA.isConsole || portB.isConsole) {
        return 'Ethernet cable cannot plug into a Console/RS232 port.';
      }
    }

    final involvesSwitch =
        devA.type == DeviceType.switch2960 || devB.type == DeviceType.switch2960;
    final startConverged =
        instantConverge || finalCable == CableType.console || !involvesSwitch;

    final linkId = 'lnk_${_idSeed++}';
    final link = NetworkLink(
      id: linkId,
      cableType: finalCable,
      deviceAId: devA.id,
      portAName: portA.name,
      deviceBId: devB.id,
      portBName: portB.name,
      converged: startConverged,
    );

    portA.connectedLinkId = linkId;
    portB.connectedLinkId = linkId;
    _links[linkId] = link;

    if (!startConverged) {
      final timer = Timer(const Duration(milliseconds: 1400), () {
        link.converged = true;
        if (devA.type.isEndDevice && devA.useDhcp) {
          requestDhcp(devA.id, silent: true);
        }
        if (devB.type.isEndDevice && devB.useDhcp) {
          requestDhcp(devB.id, silent: true);
        }
        notifyListeners();
      });
      _convergenceTimers.add(timer);
    }

    _logEvent(
      'Connected ${devA.hostname}(${portA.shortName}) to ${devB.hostname}(${portB.shortName})',
    );
    notifyListeners();
    return null;
  }

  (String tag, String detail)? _evaluateLinkFault(NetworkLink link) {
    final devA = _devices[link.deviceAId];
    final devB = _devices[link.deviceBId];
    if (devA == null || devB == null) return null;
    if (!devA.poweredOn || !devB.poweredOn) {
      final offDev = !devA.poweredOn ? devA : devB;
      return ('POWER OFF', '[PWR] ${offDev.hostname} has no power.');
    }

    final portA = devA.getPort(link.portAName);
    final portB = devB.getPort(link.portBName);
    if (portA == null || portB == null) return null;
    if (!portA.adminUp || !portB.adminUp) {
      final shutDev = !portA.adminUp ? devA : devB;
      final shutPort = !portA.adminUp ? portA : portB;
      return (
        'ADMIN SHUT',
        '[L2] ${shutDev.hostname}(${shutPort.shortName}) is administratively down.',
      );
    }

    // Validate MDI / MDI-X cable wiring
    final sameMdiGroup = devA.type.isMdi == devB.type.isMdi;
    final expectedCable = sameMdiGroup ? CableType.crossOver : CableType.straightThrough;
    if (link.cableType != expectedCable) {
      return (
        'LINK DOWN',
        '[L1] ${devA.hostname}<->${devB.hostname}: no carrier on this cable.',
      );
    }

    if (!link.converged) {
      return (
        'STP WAIT',
        '[STP] The switch port is converging.',
      );
    }
    return null;
  }

  /// Returns a concise rack badge label (`LINK DOWN`, `ADMIN SHUT`,
  /// `POWER OFF`, `STP WAIT`) when `link` is not operational, or `null` when up.
  String? linkFaultTag(NetworkLink link) {
    if (link.cableType == CableType.console) return null;
    return _evaluateLinkFault(link)?.$1;
  }

  /// Returns a one-line diagnostic message explaining why `link` is faulted.
  String? diagnoseLinkFault(NetworkLink link) {
    if (link.cableType == CableType.console) return null;
    return _evaluateLinkFault(link)?.$2;
  }

  /// Checks physical cable medium + power + interface admin state.
  bool isDataLinkOperational(NetworkLink link) {
    if (link.cableType == CableType.console) return false;
    final devA = _devices[link.deviceAId];
    final devB = _devices[link.deviceBId];
    if (devA == null || devB == null) return false;
    if (devA.getPort(link.portAName) == null ||
        devB.getPort(link.portBName) == null) {
      return false;
    }
    return _evaluateLinkFault(link) == null;
  }

  LinkLedState ledStateForEndpoint(NetworkLink link, bool isSideA) {
    if (link.cableType == CableType.console) {
      return LinkLedState.consoleCyan;
    }
    final devA = _devices[link.deviceAId];
    final devB = _devices[link.deviceBId];
    if (devA == null || devB == null || !devA.poweredOn || !devB.poweredOn) {
      return LinkLedState.redDown;
    }
    final portA = devA.getPort(link.portAName);
    final portB = devB.getPort(link.portBName);
    if (portA == null || portB == null || !portA.adminUp || !portB.adminUp) {
      return LinkLedState.redDown;
    }
    final sameMdi = devA.type.isMdi == devB.type.isMdi;
    final validCable = (sameMdi && link.cableType == CableType.crossOver) ||
        (!sameMdi && link.cableType == CableType.straightThrough);
    if (!validCable) {
      return LinkLedState.redDown;
    }
    if (!link.converged) {
      final thisDev = isSideA ? devA : devB;
      if (thisDev.type == DeviceType.switch2960) {
        return LinkLedState.amberConverging;
      }
    }
    return LinkLedState.greenUp;
  }

  /// Finds the Router/Switch connected via RS232 Console cable to a PC/Laptop.
  NetworkDevice? getConsoleTarget(String endDeviceId) {
    final dev = _devices[endDeviceId];
    if (dev == null) return null;
    final rs232 = dev.getPort('RS232');
    final linkId = rs232?.connectedLinkId;
    if (linkId == null) return null;
    final link = _links[linkId];
    if (link == null || link.cableType != CableType.console) return null;
    final peerId = link.deviceAId == endDeviceId ? link.deviceBId : link.deviceAId;
    final peer = _devices[peerId];
    if (peer == null || !peer.poweredOn) return null;
    return peer;
  }

  /// Discovers all L3 endpoints reachable across L2 switches in the same VLAN.
  List<_L2Endpoint> _discoverL2Segment({
    required NetworkDevice sourceDevice,
    required NetworkPort egressPort,
  }) {
    final linkId = egressPort.connectedLinkId;
    if (linkId == null) return const [];
    final firstLink = _links[linkId];
    if (firstLink == null || !isDataLinkOperational(firstLink)) return const [];

    final List<_L2Endpoint> results = [];
    final Set<String> visitedSwitchPorts = {};

    void traverse({
      required NetworkLink link,
      required String fromDeviceId,
      required int? tagVlan,
      required List<String> pathSoFar,
      required String sourceMac,
    }) {
      if (!isDataLinkOperational(link)) return;
      final nextDevId =
          link.deviceAId == fromDeviceId ? link.deviceBId : link.deviceAId;
      final nextPortName =
          link.deviceAId == fromDeviceId ? link.portBName : link.portAName;
      final nextDev = _devices[nextDevId];
      final nextPort = nextDev?.getPort(nextPortName);
      if (nextDev == null || nextPort == null) return;

      final updatedPath = [...pathSoFar, nextDev.id];

      if (nextDev.type.isRepeatingDevice) {
        if (!visitedSwitchPorts.add('${nextDev.id}:${nextPort.name}:$tagVlan')) return;
        for (final port in nextDev.ports) {
          final outgoing = _links[port.connectedLinkId];
          if (outgoing != null && outgoing.id != link.id) {
            traverse(link: outgoing, fromDeviceId: nextDev.id, tagVlan: tagVlan,
                pathSoFar: updatedPath, sourceMac: sourceMac);
          }
        }
        return;
      }

      if (nextDev.type != DeviceType.switch2960) {
        // Reached an L3 endpoint (Router, PC, Laptop, Server)
        // Untagged links carry traffic only if tagVlan is null (direct cable) or matches access VLAN
        results.add(
          _L2Endpoint(
            device: nextDev,
            port: nextPort,
            pathDeviceIds: updatedPath,
          ),
        );
        return;
      }

      // Entered a Switch port: determine the frame's VLAN ID inside this switch
      int frameVlan;
      if (nextPort.mode == PortMode.trunk) {
        frameVlan = tagVlan ?? nextPort.nativeVlan;
      } else {
        if (tagVlan != null && tagVlan != nextPort.accessVlan) {
          return;
        }
        frameVlan = nextPort.accessVlan;
      }

      if (!nextDev.vlans.containsKey(frameVlan)) return;

      final visitKey = '${nextDev.id}:${nextPort.name}:$frameVlan';
      if (!visitedSwitchPorts.add(visitKey)) return;

      // Learn source MAC on ingress switch port
      nextDev.macTable['$frameVlan:$sourceMac'] = nextPort.name;

      // Forward out matching ports on this switch
      for (final outPort in nextDev.ports) {
        if (outPort.name == nextPort.name || outPort.isConsole) continue;
        final outLinkId = outPort.connectedLinkId;
        if (outLinkId == null) continue;
        final outLink = _links[outLinkId];
        if (outLink == null || !isDataLinkOperational(outLink)) continue;

        if (outPort.mode == PortMode.trunk) {
          traverse(
            link: outLink,
            fromDeviceId: nextDev.id,
            tagVlan: frameVlan,
            pathSoFar: updatedPath,
            sourceMac: sourceMac,
          );
        } else if (outPort.mode == PortMode.access &&
            outPort.accessVlan == frameVlan) {
          traverse(
            link: outLink,
            fromDeviceId: nextDev.id,
            tagVlan: null,
            pathSoFar: updatedPath,
            sourceMac: sourceMac,
          );
        }
      }
    }

    traverse(
      link: firstLink,
      fromDeviceId: sourceDevice.id,
      tagVlan: null,
      pathSoFar: [sourceDevice.id],
      sourceMac: egressPort.macAddress,
    );

    return results;
  }

  /// Broadcasts DHCP Discover from an end device and assigns lease from Server-PT or IOS Router.
  String requestDhcp(String deviceId, {bool silent = false}) {
    final client = _devices[deviceId];
    if (client == null || !client.type.isEndDevice) {
      return 'Device does not support DHCP client.';
    }
    client.useDhcp = true;
    final nic = client.primaryNic;
    if (nic == null || !client.poweredOn || !nic.adminUp) {
      notifyListeners();
      return 'DHCP failed: FastEthernet0 is down.';
    }

    final peers = _discoverL2Segment(sourceDevice: client, egressPort: nic);

    // 1. Check reachable Server-PT running DHCP Service
    for (final endpoint in peers) {
      final srv = endpoint.device;
      if (srv.type == DeviceType.server &&
          srv.dhcpServiceEnabled &&
          endpoint.port.hasIp) {
        final lease = _allocateFromPool(
          pool: srv.serverDhcpPool,
          clientMac: nic.macAddress,
          reservedIps: {
            endpoint.port.ipAddress,
            if (srv.serverDhcpPool.defaultGateway.isNotEmpty)
              srv.serverDhcpPool.defaultGateway,
            if (srv.serverDhcpPool.dnsServer.isNotEmpty)
              srv.serverDhcpPool.dnsServer,
          },
        );
        if (lease != null) {
          nic.ipAddress = lease;
          nic.subnetMask = srv.serverDhcpPool.mask;
          client.defaultGateway = srv.serverDhcpPool.defaultGateway;
          client.dnsServer = srv.serverDhcpPool.dnsServer;
          if (!silent) {
            _triggerPduAnimation(
              endpoint.pathDeviceIds.reversed.toList(),
              success: true,
              protocol: 'DHCP',
            );
            _logEvent('DHCP: ${client.hostname} leased $lease from ${srv.hostname}');
          }
          notifyListeners();
          return 'DHCP request successful: $lease';
        }
      }
    }

    // 2. Check reachable Cisco Router with a matching `ip dhcp pool`
    for (final endpoint in peers) {
      final rtr = endpoint.device;
      if (rtr.type.isRouter && endpoint.port.hasIp) {
        for (final pool in rtr.dhcpPools.values) {
          if (Ipv4Utils.inSameSubnet(
            endpoint.port.ipAddress,
            pool.network,
            pool.mask,
          )) {
            final reserved = <String>{
              endpoint.port.ipAddress,
              ...rtr.dhcpExcluded,
              if (pool.defaultGateway.isNotEmpty) pool.defaultGateway,
              if (pool.dnsServer.isNotEmpty) pool.dnsServer,
            };
            final lease = _allocateFromPool(
              pool: pool,
              clientMac: nic.macAddress,
              reservedIps: reserved,
            );
            if (lease != null) {
              nic.ipAddress = lease;
              nic.subnetMask = pool.mask;
              client.defaultGateway = pool.defaultGateway.isNotEmpty
                  ? pool.defaultGateway
                  : endpoint.port.ipAddress;
              client.dnsServer = pool.dnsServer;
              if (!silent) {
                _triggerPduAnimation(
                  endpoint.pathDeviceIds.reversed.toList(),
                  success: true,
                  protocol: 'DHCP',
                );
                _logEvent('DHCP: ${client.hostname} leased $lease from ${rtr.hostname}');
              }
              notifyListeners();
              return 'DHCP request successful: $lease';
            }
          }
        }
      }
    }

    // Fallback APIPA address just like Packet Tracer when DHCP fails!
    final apipaLast = (client.id.hashCode.abs() % 200) + 10;
    nic.ipAddress = '169.254.1.$apipaLast';
    nic.subnetMask = '255.255.0.0';
    client.defaultGateway = '';
    client.dnsServer = '';
    if (!silent) {
      _logEvent('DHCP failed on ${client.hostname}. APIPA ${nic.ipAddress} used.');
    }
    notifyListeners();
    return 'DHCP failed. APIPA ${nic.ipAddress} assigned.';
  }

  String? _allocateFromPool({
    required DhcpPool pool,
    required String clientMac,
    required Set<String> reservedIps,
  }) {
    if (pool.leases.containsKey(clientMac)) {
      return pool.leases[clientMac];
    }
    if (!Ipv4Utils.isValidIp(pool.network) ||
        !Ipv4Utils.isValidMask(pool.mask)) {
      return null;
    }

    final int net = Ipv4Utils.networkInt(pool.network, pool.mask);
    final int bcast = Ipv4Utils.broadcastInt(pool.network, pool.mask);
    int start = net + 10;
    if (pool.startIp.isNotEmpty &&
        Ipv4Utils.isValidIp(pool.startIp) &&
        Ipv4Utils.inSameSubnet(pool.startIp, pool.network, pool.mask)) {
      start = Ipv4Utils.toInt(pool.startIp)!;
    }

    final used = <String>{...reservedIps, ...pool.leases.values};
    int checked = 0;
    for (int candidate = start;
        candidate < bcast && checked < pool.maxUsers;
        candidate++, checked++) {
      final ipStr = Ipv4Utils.fromInt(candidate);
      if (!used.contains(ipStr)) {
        pool.leases[clientMac] = ipStr;
        return ipStr;
      }
    }
    return null;
  }

  /// Resolves a domain name using the source device's configured DNS Server.
  TraceResult resolveDomain(String sourceDeviceId, String hostOrIp) {
    final trimmed = hostOrIp.trim();
    if (Ipv4Utils.isValidIp(trimmed)) {
      return TraceResult(
        success: true,
        hops: const [],
        message: trimmed,
        resolvedIp: trimmed,
      );
    }

    final source = _devices[sourceDeviceId];
    if (source == null) {
      return const TraceResult(
        success: false,
        hops: [],
        message: 'Source device missing.',
      );
    }
    if (!Ipv4Utils.isValidIp(source.dnsServer)) {
      return TraceResult(
        success: false,
        hops: const [],
        message: 'Ping request could not find host $trimmed. No DNS server configured.',
      );
    }

    // Verify L3 reachability to the configured DNS server
    final dnsReach = tracePacket(
      sourceDeviceId: sourceDeviceId,
      targetIp: source.dnsServer,
      animate: false,
    );
    if (!dnsReach.success) {
      return TraceResult(
        success: false,
        hops: dnsReach.hops,
        message: 'DNS request timed out (${source.dnsServer} unreachable).',
      );
    }

    // Locate the Server-PT owning `source.dnsServer`
    NetworkDevice? dnsServerDevice;
    for (final dev in _devices.values) {
      if (dev.type == DeviceType.server &&
          dev.poweredOn &&
          dev.dnsServiceEnabled &&
          dev.ports.any(
            (p) =>
                !p.isConsole && p.adminUp && p.ipAddress == source.dnsServer,
          )) {
        dnsServerDevice = dev;
        break;
      }
    }

    if (dnsServerDevice == null) {
      return TraceResult(
        success: false,
        hops: dnsReach.hops,
        message: 'DNS server ${source.dnsServer} refused query (DNS service off).',
      );
    }

    final queryLower = trimmed.toLowerCase();
    for (final rec in dnsServerDevice.dnsRecords) {
      if (rec.domain.trim().toLowerCase() == queryLower &&
          Ipv4Utils.isValidIp(rec.ipAddress)) {
        return TraceResult(
          success: true,
          hops: dnsReach.hops,
          message: 'Resolved $trimmed to ${rec.ipAddress}',
          resolvedIp: rec.ipAddress,
        );
      }
    }

    return TraceResult(
      success: false,
      hops: dnsReach.hops,
      message: 'Non-existent domain: $trimmed',
    );
  }

  /// Simulates hop-by-hop L2/L3 IPv4 packet delivery between sourceDeviceId and targetIp.
  TraceResult tracePacket({
    required String sourceDeviceId,
    required String targetIp,
    bool animate = false,
    String protocol = 'ICMP',
  }) {
    final source = _devices[sourceDeviceId];
    if (source == null || !source.poweredOn) {
      return const TraceResult(
        success: false,
        hops: [],
        message: 'Device is powered off.',
      );
    }
    if (!Ipv4Utils.isValidIp(targetIp)) {
      return TraceResult(
        success: false,
        hops: const [],
        message: 'Invalid IPv4 address: $targetIp',
      );
    }

    // Determine initial source interface
    NetworkPort? srcPort;
    if (source.type.isEndDevice) {
      srcPort = source.primaryNic;
    } else if (source.type.isRouter) {
      srcPort = _selectRouterEgressPort(source, targetIp)?.$1 ??
          source.ports.cast<NetworkPort?>().firstWhere(
                (p) => p != null && p.adminUp && p.hasIp,
                orElse: () => null,
              );
    }

    if (srcPort == null || !srcPort.adminUp || !srcPort.hasIp) {
      return const TraceResult(
        success: false,
        hops: [],
        message: '[L1/L3] Source interface has no valid IPv4 address or is down.',
      );
    }
    final String packetSrcIp = srcPort.ipAddress;

    // Self-ping check
    if (source.ports.any((p) => p.adminUp && p.ipAddress == targetIp)) {
      return TraceResult(
        success: true,
        hops: [
          TraceHop(
            deviceId: source.id,
            hostname: source.hostname,
            ipLabel: srcPort.ipAddress,
          ),
        ],
        message: 'Reply from $targetIp: bytes=32 time<1ms TTL=128',
        resolvedIp: targetIp,
        rttMs: 1,
      );
    }

    final List<TraceHop> l3Hops = [
      TraceHop(
        deviceId: source.id,
        hostname: source.hostname,
        ipLabel: srcPort.ipAddress,
      ),
    ];
    final List<String> visualDevicePath = [source.id];

    NetworkDevice currentDevice = source;
    int ttl = 16;

    while (ttl-- > 0) {
      String nextHopIp = targetIp;
      NetworkPort? egressPort;

      if (currentDevice.type.isEndDevice) {
        egressPort = currentDevice.primaryNic;
        if (egressPort == null || !egressPort.adminUp || !egressPort.hasIp) {
          return _finishTrace(
            success: false,
            hops: l3Hops,
            visualPath: visualDevicePath,
            message: 'Request timed out.',
            animate: animate,
            protocol: protocol,
          );
        }
        if (!Ipv4Utils.inSameSubnet(
          egressPort.ipAddress,
          targetIp,
          egressPort.subnetMask,
        )) {
          if (!Ipv4Utils.isValidIp(currentDevice.defaultGateway)) {
            return _finishTrace(
              success: false,
              hops: l3Hops,
              visualPath: visualDevicePath,
              message: 'PING: transmit failed. Default gateway not set.',
              animate: animate,
              protocol: protocol,
            );
          }
          nextHopIp = currentDevice.defaultGateway;
        }
      } else if (currentDevice.type.isRouter) {
        // Did packet arrive at one of this router's own active interfaces?
        if (currentDevice.ports.any((p) => p.adminUp && p.ipAddress == targetIp)) {
          return _finishTrace(
            success: true,
            hops: l3Hops,
            visualPath: visualDevicePath,
            message:
                'Reply from $targetIp: bytes=32 time=${l3Hops.length * 2}ms TTL=${255 - l3Hops.length}',
            resolvedIp: targetIp,
            rttMs: l3Hops.length * 2,
            animate: animate,
            protocol: protocol,
          );
        }

        final routeDecision = _selectRouterEgressPort(currentDevice, targetIp);
        if (routeDecision == null) {
          return _finishTrace(
            success: false,
            hops: l3Hops,
            visualPath: visualDevicePath,
            message:
                '[L3] Reply from ${l3Hops.last.ipLabel}: Destination host unreachable.',
            animate: animate,
            protocol: protocol,
          );
        }
        egressPort = routeDecision.$1;
        nextHopIp = routeDecision.$2;
        if (egressPort.outboundAcl != null &&
            !_aclPermits(currentDevice, egressPort.outboundAcl!, packetSrcIp, targetIp)) {
          return _finishTrace(
            success: false,
            hops: l3Hops,
            visualPath: visualDevicePath,
            message:
                '[L3/ACL] Packet dropped outbound by access-list ${egressPort.outboundAcl}.',
            animate: animate,
            protocol: protocol,
          );
        }
      } else {
        break;
      }

      // ARP / L2 lookup for `nextHopIp` out `egressPort`
      final peers = _discoverL2Segment(
        sourceDevice: currentDevice,
        egressPort: egressPort,
      );

      _L2Endpoint? matchedEndpoint;
      for (final ep in peers) {
        if (ep.port.adminUp && ep.port.ipAddress == nextHopIp) {
          matchedEndpoint = ep;
          break;
        }
      }

      if (matchedEndpoint == null) {
        return _finishTrace(
          success: false,
          hops: l3Hops,
          visualPath: visualDevicePath,
          message: '[L1/L2] Request timed out.',
          animate: animate,
          protocol: protocol,
        );
      }

      if (matchedEndpoint.device.type.isRouter &&
          matchedEndpoint.port.inboundAcl != null &&
          !_aclPermits(
            matchedEndpoint.device,
            matchedEndpoint.port.inboundAcl!,
            packetSrcIp,
            targetIp,
          )) {
        return _finishTrace(
          success: false,
          hops: l3Hops,
          visualPath: visualDevicePath,
          message:
              '[L3/ACL] Packet blocked inbound by access-list ${matchedEndpoint.port.inboundAcl}.',
          animate: animate,
          protocol: protocol,
        );
      }

      // Record ARP cache on both sides
      currentDevice.arpTable[nextHopIp] = matchedEndpoint.port.macAddress;
      matchedEndpoint.device.arpTable[egressPort.ipAddress] =
          egressPort.macAddress;

      // Append intermediate switch/device visual hops
      for (int i = 1; i < matchedEndpoint.pathDeviceIds.length; i++) {
        visualDevicePath.add(matchedEndpoint.pathDeviceIds[i]);
      }

      l3Hops.add(
        TraceHop(
          deviceId: matchedEndpoint.device.id,
          hostname: matchedEndpoint.device.hostname,
          ipLabel: matchedEndpoint.port.ipAddress,
        ),
      );

      if (matchedEndpoint.port.ipAddress == targetIp ||
          matchedEndpoint.device.ports
              .any((p) => p.adminUp && p.ipAddress == targetIp)) {
        return _finishTrace(
          success: true,
          hops: l3Hops,
          visualPath: visualDevicePath,
          message:
              'Reply from $targetIp: bytes=32 time=${l3Hops.length * 3}ms TTL=${128 - l3Hops.length}',
          resolvedIp: targetIp,
          rttMs: l3Hops.length * 3,
          animate: animate,
          protocol: protocol,
        );
      }

      currentDevice = matchedEndpoint.device;
    }

    return _finishTrace(
      success: false,
      hops: l3Hops,
      visualPath: visualDevicePath,
      message: 'TTL expired in transit.',
      animate: animate,
      protocol: protocol,
    );
  }

  TraceResult _finishTrace({
    required bool success,
    required List<TraceHop> hops,
    required List<String> visualPath,
    required String message,
    required bool animate,
    required String protocol,
    String? resolvedIp,
    int rttMs = 4,
  }) {
    if (animate && visualPath.length >= 2) {
      _triggerPduAnimation(visualPath, success: success, protocol: protocol);
    }
    return TraceResult(
      success: success,
      hops: hops,
      message: message,
      resolvedIp: resolvedIp,
      rttMs: rttMs,
    );
  }

  /// Longest-prefix routing lookup across connected interfaces and static routes.
  (NetworkPort, String)? _selectRouterEgressPort(
    NetworkDevice router,
    String targetIp,
  ) {
    int bestPrefix = -1;
    NetworkPort? bestPort;
    String? bestNextHop;

    // 1. Directly connected active interfaces
    for (final port in router.ports) {
      if (port.isConsole || !port.adminUp || !port.hasIp) continue;
      if (Ipv4Utils.inSameSubnet(targetIp, port.ipAddress, port.subnetMask)) {
        final plen = Ipv4Utils.prefixLength(port.subnetMask);
        if (plen > bestPrefix) {
          bestPrefix = plen;
          bestPort = port;
          bestNextHop = targetIp;
        }
      }
    }

    // 2. Static routes (including 0.0.0.0/0 default route)
    for (final route in router.staticRoutes) {
      final matchesDefault =
          route.network == '0.0.0.0' && route.mask == '0.0.0.0';
      final matchesSubnet = matchesDefault ||
          Ipv4Utils.inSameSubnet(targetIp, route.network, route.mask);
      if (!matchesSubnet) continue;

      final plen = matchesDefault ? 0 : Ipv4Utils.prefixLength(route.mask);
      if (plen > bestPrefix) {
        // Find which local active interface reaches `route.nextHop`
        for (final port in router.ports) {
          if (port.isConsole || !port.adminUp || !port.hasIp) continue;
          if (Ipv4Utils.inSameSubnet(
            route.nextHop,
            port.ipAddress,
            port.subnetMask,
          )) {
            bestPrefix = plen;
            bestPort = port;
            bestNextHop = route.nextHop;
            break;
          }
        }
      }
    }

    // Specific static routes (prefix > 0) win by longest-prefix match before OSPF;
    // 0.0.0.0/0 default routes only apply as last resort if OSPF has no specific path.
    if (bestPort != null && bestNextHop != null && bestPrefix > 0) {
      return (bestPort, bestNextHop);
    }

    // 3. Single-Area OSPFv2 dynamic route discovery
    if (router.ospfProcessId != null && router.ospfNetworks.isNotEmpty) {
      final ospfPick = _findOspfNextHop(router, targetIp);
      if (ospfPick != null) return ospfPick;
    }

    if (bestPort != null && bestNextHop != null) {
      return (bestPort, bestNextHop);
    }

    return null;
  }

  static bool _matchesWildcard(String ip, String net, String wildcard) {
    if (net == 'any') return true;
    final int? ipInt = Ipv4Utils.toInt(ip);
    final int? netInt = Ipv4Utils.toInt(net);
    final int? wcInt = Ipv4Utils.toInt(wildcard);
    if (ipInt == null || netInt == null || wcInt == null) return false;
    final int mask = (~wcInt) & 0xFFFFFFFF;
    return ((ipInt & mask) >>> 0) == ((netInt & mask) >>> 0);
  }

  bool _aclPermits(
    NetworkDevice router,
    String aclId,
    String srcIp,
    String dstIp,
  ) {
    final rules = router.aclRules.where((r) => r.listId == aclId).toList();
    if (rules.isEmpty) return true;
    for (final r in rules) {
      final srcMatch = _matchesWildcard(srcIp, r.srcIp, r.srcWildcard);
      final dstMatch = _matchesWildcard(dstIp, r.dstIp, r.dstWildcard);
      if (srcMatch && dstMatch) return r.permit;
    }
    return false;
  }

  bool _isPortInOspf(NetworkDevice router, NetworkPort port) {
    if (router.ospfProcessId == null || !port.adminUp || !port.hasIp) {
      return false;
    }
    for (final net in router.ospfNetworks) {
      if (_matchesWildcard(port.ipAddress, net.network, net.wildcard)) {
        return true;
      }
    }
    return false;
  }

  /// Finds OSPF neighbors (`routerId -> (peerDevice, localPort, peerIp)`).
  List<(NetworkDevice, NetworkPort, String)> ospfNeighborsFor(
    NetworkDevice router,
  ) {
    if (router.ospfProcessId == null) return const [];
    final List<(NetworkDevice, NetworkPort, String)> result = [];
    for (final port in router.ports) {
      if (port.isConsole ||
          router.ospfPassiveInterfaces.contains(port.name) ||
          !_isPortInOspf(router, port)) {
        continue;
      }
      final peers = _discoverL2Segment(sourceDevice: router, egressPort: port);
      for (final ep in peers) {
        if (ep.device.id == router.id ||
            !ep.device.type.isRouter ||
            ep.device.ospfProcessId == null ||
            ep.device.ospfPassiveInterfaces.contains(ep.port.name) ||
            !_isPortInOspf(ep.device, ep.port)) {
          continue;
        }
        result.add((ep.device, port, ep.port.ipAddress));
      }
    }
    return result;
  }

  (NetworkPort, String)? _findOspfNextHop(
    NetworkDevice startRouter,
    String targetIp,
  ) {
    final visited = <String>{startRouter.id};
    final queue = <(NetworkDevice, NetworkPort, String)>[];

    for (final (nbr, localPort, nbrIp) in ospfNeighborsFor(startRouter)) {
      if (visited.add(nbr.id)) {
        queue.add((nbr, localPort, nbrIp));
      }
    }

    int head = 0;
    while (head < queue.length) {
      final (cur, firstPort, firstNextHop) = queue[head++];
      for (final p in cur.ports) {
        if (_isPortInOspf(cur, p) &&
            Ipv4Utils.inSameSubnet(targetIp, p.ipAddress, p.subnetMask)) {
          return (firstPort, firstNextHop);
        }
      }
      for (final (nbr, _, _) in ospfNeighborsFor(cur)) {
        if (visited.add(nbr.id)) {
          queue.add((nbr, firstPort, firstNextHop));
        }
      }
    }
    return null;
  }

  String printTestPage(String sourceId, String address) {
    final lookup = resolveDomain(sourceId, address);
    final ip = lookup.resolvedIp;
    if (!lookup.success || ip == null) return lookup.message;
    final route = tracePacket(sourceDeviceId: sourceId, targetIp: ip,
        animate: false, protocol: 'Print');
    if (!route.success) return route.message;
    final target = getDevice(route.hops.last.deviceId);
    if (target == null || target.type != DeviceType.printer) {
      return 'No printer at $ip.';
    }
    target.pagesPrinted++;
    _logEvent('${_devices[sourceId]!.hostname} printed a test page on ${target.hostname}.');
    notifyListeners();
    return 'Test page printed on ${target.hostname}.';
  }

  /// Sends a Simple PDU envelope between two devices on the canvas.
  String sendSimplePdu(
    String sourceId,
    String destId, {
    void Function(String targetIp)? onSuccessfulPing,
  }) {
    final src = _devices[sourceId];
    final dst = _devices[destId];
    if (src == null || dst == null) return 'Invalid PDU endpoints.';

    String? dstIp;
    if (dst.type.isEndDevice) {
      dstIp = dst.primaryNic?.ipAddress;
    } else if (dst.type.isRouter) {
      dstIp = dst.ports
          .cast<NetworkPort?>()
          .firstWhere(
            (p) => p != null && p.adminUp && p.hasIp,
            orElse: () => null,
          )
          ?.ipAddress;
    }

    if (dstIp == null || !Ipv4Utils.isValidIp(dstIp)) {
      _logEvent('PDU ${src.hostname} -> ${dst.hostname}: FAILED (${dst.hostname} has no IP)');
      notifyListeners();
      return '${dst.hostname} has no functional IPv4 port.';
    }

    final result = tracePacket(
      sourceDeviceId: sourceId,
      targetIp: dstIp,
      animate: true,
      protocol: 'ICMP',
    );
    if (result.success) onSuccessfulPing?.call(dstIp);
    final status = result.success ? 'SUCCESSFUL (${result.rttMs}ms)' : 'FAILED';
    final summary = 'PDU ${src.hostname} -> ${dst.hostname} ($dstIp): $status';
    _logEvent(summary);
    notifyListeners();
    return summary;
  }

  void _triggerPduAnimation(
    List<String> devicePath, {
    required bool success,
    required String protocol,
  }) {
    if (devicePath.length < 2) return;
    activePdu = AnimatedPdu(
      id: 'pdu_${_idSeed++}',
      devicePath: devicePath,
      success: success,
      protocol: protocol,
    );
    notifyListeners();
  }

  void clearActivePdu() {
    if (activePdu != null) {
      activePdu = null;
      notifyListeners();
    }
  }

  void notifyConfigChanged() {
    notifyListeners();
  }

  /// Loads a ready-to-explore dual-LAN CCNA lab with Router, Switch, DHCP+DNS Server, PC, and Laptop.
  void loadSampleLab() {
    clearCanvas();

    final router = addDevice(DeviceType.router2911, const Offset(390, 88));
    final sw = addDevice(DeviceType.switch2960, const Offset(240, 210));
    final server = addDevice(DeviceType.server, const Offset(95, 105));
    final pc0 = addDevice(DeviceType.pc, const Offset(105, 315));
    final laptop0 = addDevice(DeviceType.laptop, const Offset(345, 320));
    final branchPc = addDevice(DeviceType.pc, const Offset(565, 235));

    final printer = addDevice(DeviceType.printer, const Offset(550, 86));
    printer.primaryNic!
      ..ipAddress = '192.168.10.30'
      ..subnetMask = '255.255.255.0';
    printer.defaultGateway = '192.168.10.1';
    server.dnsRecords.add(DnsRecord(domain: 'printer.lab', ipAddress: '192.168.10.30'));
    connectDevices(
      deviceAId: printer.id,
      deviceBId: sw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/4',
      instantConverge: true,
    );

    // Configure Router0: LAN A (192.168.10.1/24) and LAN B (192.168.20.1/24)
    final gi0 = router.getPort('GigabitEthernet0/0')!;
    gi0.ipAddress = '192.168.10.1';
    gi0.subnetMask = '255.255.255.0';
    gi0.adminUp = true;

    final gi1 = router.getPort('GigabitEthernet0/1')!;
    gi1.ipAddress = '192.168.20.1';
    gi1.subnetMask = '255.255.255.0';
    gi1.adminUp = true;

    // Configure Server0: Static IP 192.168.10.2 + DHCP Service + DNS Service
    final srvNic = server.primaryNic!;
    srvNic.ipAddress = '192.168.10.2';
    srvNic.subnetMask = '255.255.255.0';
    server.defaultGateway = '192.168.10.1';
    server.dnsServer = '192.168.10.2';
    server.dhcpServiceEnabled = true;
    server.serverDhcpPool
      ..network = '192.168.10.0'
      ..mask = '255.255.255.0'
      ..defaultGateway = '192.168.10.1'
      ..dnsServer = '192.168.10.2'
      ..startIp = '192.168.10.50'
      ..maxUsers = 50;
    server.dnsServiceEnabled = true;
    server.dnsRecords.addAll([
      DnsRecord(domain: 'nettrace.lab', ipAddress: '192.168.10.2'),
      DnsRecord(domain: 'branch.lab', ipAddress: '192.168.20.10'),
      DnsRecord(domain: 'gateway.lab', ipAddress: '192.168.10.1'),
    ]);

    // Configure Laptop0 (Static on LAN 10) and PC1 (Static on Branch LAN 20)
    laptop0.primaryNic!
      ..ipAddress = '192.168.10.15'
      ..subnetMask = '255.255.255.0';
    laptop0.defaultGateway = '192.168.10.1';
    laptop0.dnsServer = '192.168.10.2';

    branchPc.primaryNic!
      ..ipAddress = '192.168.20.10'
      ..subnetMask = '255.255.255.0';
    branchPc.defaultGateway = '192.168.20.1';
    branchPc.dnsServer = '192.168.10.2';

    // Cable devices (instantConverge so sample lab starts green and ready)
    connectDevices(
      deviceAId: router.id,
      deviceBId: sw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'GigabitEthernet0/0',
      portBName: 'GigabitEthernet0/1',
      instantConverge: true,
    );
    connectDevices(
      deviceAId: server.id,
      deviceBId: sw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/1',
      instantConverge: true,
    );
    connectDevices(
      deviceAId: pc0.id,
      deviceBId: sw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/2',
      instantConverge: true,
    );
    connectDevices(
      deviceAId: laptop0.id,
      deviceBId: sw.id,
      requestedCable: CableType.straightThrough,
      portAName: 'FastEthernet0',
      portBName: 'FastEthernet0/3',
      instantConverge: true,
    );
    // Router <-> PC direct connection uses Cross-Over cable!
    connectDevices(
      deviceAId: router.id,
      deviceBId: branchPc.id,
      requestedCable: CableType.crossOver,
      portAName: 'GigabitEthernet0/1',
      portBName: 'FastEthernet0',
      instantConverge: true,
    );

    // Lease PC0 IP via DHCP from Server0!
    requestDhcp(pc0.id, silent: true);

    eventLog.clear();
    _logEvent('Loaded CCNA Sample Lab (LAN 10 + Branch LAN 20 + DHCP/DNS)');
    notifyListeners();
  }

  Map<String, dynamic> toJson() => {
    'idSeed': _idSeed,
    'macSeed': _macSeed,
    'devices': [
      for (final dev in _devices.values)
        {
          'id': dev.id,
          'type': dev.type.name,
          'hostname': dev.hostname,
          'dx': dev.position.dx,
          'dy': dev.position.dy,
          'poweredOn': dev.poweredOn,
          'useDhcp': dev.useDhcp,
          'defaultGateway': dev.defaultGateway,
          'dnsServer': dev.dnsServer,
          'dhcpServiceEnabled': dev.dhcpServiceEnabled,
          'dnsServiceEnabled': dev.dnsServiceEnabled,
          'managementIp': dev.managementIp,
          'managementMask': dev.managementMask,
          'rapidPvstEnabled': dev.rapidPvstEnabled,
          'stpPriority': dev.stpPriority,
          'dhcpPools': [
            for (final pool in dev.dhcpPools.values)
              {
                'name': pool.name,
                'network': pool.network,
                'mask': pool.mask,
                'defaultGateway': pool.defaultGateway,
                'dnsServer': pool.dnsServer,
                'startIp': pool.startIp,
                'maxUsers': pool.maxUsers,
              },
          ],
          'dhcpExcluded': dev.dhcpExcluded.toList(),
          if (dev.ospfProcessId != null) 'ospfProcessId': dev.ospfProcessId,
          'ospfRouterId': dev.ospfRouterId,
          'ospfNetworks': [
            for (final net in dev.ospfNetworks)
              {
                'network': net.network,
                'wildcard': net.wildcard,
                'area': net.area,
              },
          ],
          'ospfPassiveInterfaces': dev.ospfPassiveInterfaces.toList(),
          'aclRules': [
            for (final rule in dev.aclRules)
              {
                'listId': rule.listId,
                'permit': rule.permit,
                'protocol': rule.protocol,
                'srcIp': rule.srcIp,
                'srcWildcard': rule.srcWildcard,
                'dstIp': rule.dstIp,
                'dstWildcard': rule.dstWildcard,
              },
          ],
          'natOverloadEnabled': dev.natOverloadEnabled,
          'natSourceAcl': dev.natSourceAcl,
          'natOutsideInterface': dev.natOutsideInterface,
          'sshEnabled': dev.sshEnabled,
          'enableSecret': dev.enableSecret,
          'bannerMotd': dev.bannerMotd,
          'ipv6RoutingEnabled': dev.ipv6RoutingEnabled,
          'wirelessWlanEnabled': dev.wirelessWlanEnabled,
          'wirelessSsid': dev.wirelessSsid,
          'wirelessSecurityMode': dev.wirelessSecurityMode,
          'serverDhcpPool': {
            'name': dev.serverDhcpPool.name,
            'network': dev.serverDhcpPool.network,
            'mask': dev.serverDhcpPool.mask,
            'defaultGateway': dev.serverDhcpPool.defaultGateway,
            'dnsServer': dev.serverDhcpPool.dnsServer,
            'startIp': dev.serverDhcpPool.startIp,
            'maxUsers': dev.serverDhcpPool.maxUsers,
          },
          'dnsRecords': [
            for (final rec in dev.dnsRecords)
              {'domain': rec.domain, 'ipAddress': rec.ipAddress},
          ],
          'staticRoutes': [
            for (final route in dev.staticRoutes)
              {
                'network': route.network,
                'mask': route.mask,
                'nextHop': route.nextHop,
              },
          ],
          'vlans': {
            for (final entry in dev.vlans.entries)
              entry.key.toString(): entry.value,
          },
          'ports': [
            for (final port in dev.ports)
              {
                'name': port.name,
                'shortName': port.shortName,
                'macAddress': port.macAddress,
                'mode': port.mode.name,
                'adminUp': port.adminUp,
                'ipAddress': port.ipAddress,
                'subnetMask': port.subnetMask,
                'accessVlan': port.accessVlan,
                'nativeVlan': port.nativeVlan,
                'helperAddress': port.helperAddress,
                if (port.channelGroup != null) 'channelGroup': port.channelGroup,
                'channelMode': port.channelMode,
                'ipv6Address': port.ipv6Address,
                'portSecurityEnabled': port.portSecurityEnabled,
                'portSecurityMaxMac': port.portSecurityMaxMac,
                'portSecuritySticky': port.portSecuritySticky,
                'portSecurityViolation': port.portSecurityViolation,
                'natDirection': port.natDirection,
                if (port.inboundAcl != null) 'inboundAcl': port.inboundAcl,
                if (port.outboundAcl != null) 'outboundAcl': port.outboundAcl,
              },
          ],
        },
    ],
    'links': [
      for (final link in _links.values)
        {
          'id': link.id,
          'cableType': link.cableType.name,
          'deviceAId': link.deviceAId,
          'portAName': link.portAName,
          'deviceBId': link.deviceBId,
          'portBName': link.portBName,
        },
    ],
  };

  bool loadFromJson(Map<String, dynamic> data) {
    final rawDevices = data['devices'];
    final rawLinks = data['links'];
    if (rawDevices is! Iterable || rawLinks is! Iterable) return false;

    for (final timer in _convergenceTimers) {
      timer.cancel();
    }
    _convergenceTimers.clear();
    _devices.clear();
    _links.clear();
    _nameCounters.clear();
    activePdu = null;

    var maxIdNum = 0;
    for (final item in rawDevices) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final id = map['id'] as String? ?? '';
      final typeName = map['type'] as String? ?? '';
      final type = DeviceType.values.where((t) => t.name == typeName).firstOrNull;
      if (id.isEmpty || type == null) continue;

      final ports = <NetworkPort>[];
      final rawPorts = map['ports'];
      if (rawPorts is Iterable) {
        for (final p in rawPorts) {
          if (p is! Map) continue;
          final pm = Map<String, dynamic>.from(p);
          final modeName = pm['mode'] as String? ?? 'access';
          final mode = PortMode.values.where((m) => m.name == modeName).firstOrNull ??
              PortMode.access;
          ports.add(
            NetworkPort(
              name: pm['name'] as String? ?? 'FastEthernet0',
              shortName: pm['shortName'] as String? ?? 'Fa0',
              macAddress: pm['macAddress'] as String? ?? _nextMac(),
              mode: mode,
              adminUp: pm['adminUp'] as bool? ?? true,
              ipAddress: pm['ipAddress'] as String? ?? '',
              subnetMask: pm['subnetMask'] as String? ?? '',
              accessVlan: (pm['accessVlan'] as num?)?.toInt() ?? 1,
            )
              ..nativeVlan = (pm['nativeVlan'] as num?)?.toInt() ?? 1
              ..helperAddress = pm['helperAddress'] as String? ?? ''
              ..channelGroup = (pm['channelGroup'] as num?)?.toInt()
              ..channelMode = pm['channelMode'] as String? ?? ''
              ..ipv6Address = pm['ipv6Address'] as String? ?? ''
              ..portSecurityEnabled = pm['portSecurityEnabled'] as bool? ?? false
              ..portSecurityMaxMac = (pm['portSecurityMaxMac'] as num?)?.toInt() ?? 1
              ..portSecuritySticky = pm['portSecuritySticky'] as bool? ?? false
              ..portSecurityViolation =
                  pm['portSecurityViolation'] as String? ?? 'shutdown'
              ..natDirection = pm['natDirection'] as String? ?? ''
              ..inboundAcl = pm['inboundAcl'] as String?
              ..outboundAcl = pm['outboundAcl'] as String?,
          );
        }
      }

      final dev = NetworkDevice(
        id: id,
        type: type,
        hostname: map['hostname'] as String? ?? type.defaultPrefix,
        position: Offset(
          (map['dx'] as num?)?.toDouble() ?? 120,
          (map['dy'] as num?)?.toDouble() ?? 120,
        ),
        ports: ports,
      )
        ..poweredOn = map['poweredOn'] as bool? ?? true
        ..useDhcp = map['useDhcp'] as bool? ?? false
        ..defaultGateway = map['defaultGateway'] as String? ?? ''
        ..dnsServer = map['dnsServer'] as String? ?? ''
        ..dhcpServiceEnabled = map['dhcpServiceEnabled'] as bool? ?? false
        ..dnsServiceEnabled = map['dnsServiceEnabled'] as bool? ?? false
        ..managementIp = map['managementIp'] as String? ?? ''
        ..managementMask = map['managementMask'] as String? ?? ''
        ..rapidPvstEnabled = map['rapidPvstEnabled'] as bool? ?? false
        ..stpPriority = (map['stpPriority'] as num?)?.toInt() ?? 32768
        ..ospfProcessId = (map['ospfProcessId'] as num?)?.toInt()
        ..ospfRouterId = map['ospfRouterId'] as String? ?? ''
        ..natOverloadEnabled = map['natOverloadEnabled'] as bool? ?? false
        ..natSourceAcl = map['natSourceAcl'] as String? ?? ''
        ..natOutsideInterface = map['natOutsideInterface'] as String? ?? ''
        ..sshEnabled = map['sshEnabled'] as bool? ?? false
        ..enableSecret = map['enableSecret'] as String? ?? ''
        ..bannerMotd = map['bannerMotd'] as String? ?? ''
        ..ipv6RoutingEnabled = map['ipv6RoutingEnabled'] as bool? ?? false
        ..wirelessWlanEnabled = map['wirelessWlanEnabled'] as bool? ?? false
        ..wirelessSsid = map['wirelessSsid'] as String? ?? ''
        ..wirelessSecurityMode = map['wirelessSecurityMode'] as String? ?? '';

      if (map['dhcpPools'] is Iterable) {
        for (final p in map['dhcpPools'] as Iterable) {
          if (p is! Map) continue;
          final pm = Map<String, dynamic>.from(p);
          final name = pm['name'] as String? ?? '';
          if (name.isEmpty) continue;
          dev.dhcpPools[name] = DhcpPool(
            name: name,
            network: pm['network'] as String? ?? '192.168.1.0',
            mask: pm['mask'] as String? ?? '255.255.255.0',
            defaultGateway: pm['defaultGateway'] as String? ?? '',
            dnsServer: pm['dnsServer'] as String? ?? '',
            startIp: pm['startIp'] as String? ?? '',
            maxUsers: (pm['maxUsers'] as num?)?.toInt() ?? 50,
          );
        }
      }

      if (map['dhcpExcluded'] is Iterable) {
        for (final ip in map['dhcpExcluded'] as Iterable) {
          dev.dhcpExcluded.add(ip.toString());
        }
      }

      if (map['ospfNetworks'] is Iterable) {
        for (final n in map['ospfNetworks'] as Iterable) {
          if (n is! Map) continue;
          final nm = Map<String, dynamic>.from(n);
          dev.ospfNetworks.add(
            OspfNetwork(
              network: nm['network'] as String? ?? '',
              wildcard: nm['wildcard'] as String? ?? '',
              area: (nm['area'] as num?)?.toInt() ?? 0,
            ),
          );
        }
      }

      if (map['ospfPassiveInterfaces'] is Iterable) {
        for (final iface in map['ospfPassiveInterfaces'] as Iterable) {
          dev.ospfPassiveInterfaces.add(iface.toString());
        }
      }

      if (map['aclRules'] is Iterable) {
        for (final a in map['aclRules'] as Iterable) {
          if (a is! Map) continue;
          final am = Map<String, dynamic>.from(a);
          dev.aclRules.add(
            AclRule(
              listId: am['listId'] as String? ?? '1',
              permit: am['permit'] as bool? ?? true,
              protocol: am['protocol'] as String? ?? 'ip',
              srcIp: am['srcIp'] as String? ?? '0.0.0.0',
              srcWildcard: am['srcWildcard'] as String? ?? '255.255.255.255',
              dstIp: am['dstIp'] as String? ?? '0.0.0.0',
              dstWildcard: am['dstWildcard'] as String? ?? '255.255.255.255',
            ),
          );
        }
      }

      if (map['serverDhcpPool'] is Map) {
        final pool = Map<String, dynamic>.from(map['serverDhcpPool'] as Map);
        dev.serverDhcpPool
          ..network = pool['network'] as String? ?? '192.168.10.0'
          ..mask = pool['mask'] as String? ?? '255.255.255.0'
          ..defaultGateway = pool['defaultGateway'] as String? ?? '192.168.10.1'
          ..dnsServer = pool['dnsServer'] as String? ?? '192.168.10.2'
          ..startIp = pool['startIp'] as String? ?? '192.168.10.50'
          ..maxUsers = (pool['maxUsers'] as num?)?.toInt() ?? 50;
      }

      if (map['dnsRecords'] is Iterable) {
        for (final r in map['dnsRecords'] as Iterable) {
          if (r is! Map) continue;
          final rm = Map<String, dynamic>.from(r);
          final domain = rm['domain'] as String? ?? '';
          final ip = rm['ipAddress'] as String? ?? '';
          if (domain.isNotEmpty && ip.isNotEmpty) {
            dev.dnsRecords.add(DnsRecord(domain: domain, ipAddress: ip));
          }
        }
      }

      if (map['staticRoutes'] is Iterable) {
        for (final r in map['staticRoutes'] as Iterable) {
          if (r is! Map) continue;
          final rm = Map<String, dynamic>.from(r);
          dev.staticRoutes.add(
            StaticRoute(
              network: rm['network'] as String? ?? '',
              mask: rm['mask'] as String? ?? '',
              nextHop: rm['nextHop'] as String? ?? '',
            ),
          );
        }
      }

      if (map['vlans'] is Map) {
        dev.vlans.clear();
        (map['vlans'] as Map).forEach((k, v) {
          final vlanId = int.tryParse(k.toString());
          if (vlanId != null) dev.vlans[vlanId] = v.toString();
        });
      }

      _devices[id] = dev;
      _nameCounters[type] = (_nameCounters[type] ?? 0) + 1;
      final parsedNum = int.tryParse(id.replaceFirst('dev_', ''));
      if (parsedNum != null && parsedNum > maxIdNum) maxIdNum = parsedNum;
    }

    _idSeed = ((data['idSeed'] as num?)?.toInt() ?? (maxIdNum + 1)).clamp(
      maxIdNum + 1,
      999999,
    );
    _macSeed = ((data['macSeed'] as num?)?.toInt() ?? 1).clamp(1, 999999);

    for (final item in rawLinks) {
      if (item is! Map) continue;
      final lm = Map<String, dynamic>.from(item);
      final cableName = lm['cableType'] as String? ?? 'straightThrough';
      final cable =
          CableType.values.where((c) => c.name == cableName).firstOrNull ??
              CableType.straightThrough;
      connectDevices(
        deviceAId: lm['deviceAId'] as String? ?? '',
        deviceBId: lm['deviceBId'] as String? ?? '',
        requestedCable: cable,
        portAName: lm['portAName'] as String?,
        portBName: lm['portBName'] as String?,
        instantConverge: true,
      );
    }

    eventLog.clear();
    _logEvent('Restored saved Sandbox topology.');
    notifyListeners();
    return true;
  }
}

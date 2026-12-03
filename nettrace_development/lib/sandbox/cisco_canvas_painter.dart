import 'dart:math';
import 'package:flutter/material.dart';
import 'package:nettrace_development/sandbox/network_engine.dart';

/// Named dashed zone boundary drawn on the Cisco blueprint canvas.
class BlueprintZoneBox {
  const BlueprintZoneBox({
    required this.rect,
    required this.label,
    this.borderColor = const Color(0xFF28426B),
  });

  final Rect rect;
  final String label;
  final Color borderColor;
}

/// Computes a perpendicular offset so multiple parallel links between the same
/// device pair display side by side without overlapping LEDs or port labels.
Offset computeLinkParallelOffset(SandboxTopology topology, NetworkLink link) {
  final devA = topology.getDevice(link.deviceAId);
  final devB = topology.getDevice(link.deviceBId);
  if (devA == null || devB == null) return Offset.zero;

  final bool aFirst = link.deviceAId.compareTo(link.deviceBId) <= 0;
  final String loId = aFirst ? link.deviceAId : link.deviceBId;
  final String hiId = aFirst ? link.deviceBId : link.deviceAId;

  final siblings = topology.links.where((l) {
    final bool lFirst = l.deviceAId.compareTo(l.deviceBId) <= 0;
    final String lLo = lFirst ? l.deviceAId : l.deviceBId;
    final String lHi = lFirst ? l.deviceBId : l.deviceAId;
    return lLo == loId && lHi == hiId;
  }).toList();

  if (siblings.length <= 1) return Offset.zero;

  final int idx = siblings.indexOf(link);
  if (idx < 0) return Offset.zero;

  final Offset loPos = aFirst ? devA.position : devB.position;
  final Offset hiPos = aFirst ? devB.position : devA.position;
  final Offset delta = hiPos - loPos;
  final double dist = delta.distance;
  if (dist < 1) return Offset.zero;

  final Offset perp = Offset(-delta.dy / dist, delta.dx / dist);
  final double shift = (idx - (siblings.length - 1) / 2.0) * 16.0;
  return perp * shift;
}

/// Returns the rendered midpoint of a link including any parallel separation offset.
Offset computeLinkMidpoint(SandboxTopology topology, NetworkLink link) {
  final devA = topology.getDevice(link.deviceAId);
  final devB = topology.getDevice(link.deviceBId);
  if (devA == null || devB == null) return Offset.zero;
  return (devA.position + devB.position) / 2 +
      computeLinkParallelOffset(topology, link);
}

/// Shared Packet Tracer blueprint grid, cables, endpoint LEDs, and port badges.
class CiscoTopologyCanvasPainter extends CustomPainter {
  CiscoTopologyCanvasPainter({
    required this.topology,
    this.visibleDeviceIds,
    this.zones = const [],
    this.showFaultBadges = true,
  });

  final SandboxTopology topology;
  final Set<String>? visibleDeviceIds;
  final List<BlueprintZoneBox> zones;
  final bool showFaultBadges;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Blueprint grid lines
    final Paint minorGrid = Paint()
      ..color = const Color(0xFF131D31)
      ..strokeWidth = 1;
    final Paint majorGrid = Paint()
      ..color = const Color(0xFF1A2944)
      ..strokeWidth = 1.2;

    const double step = 40;
    for (double x = 0; x <= size.width; x += step) {
      final bool isMajor = (x % 160) == 0;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        isMajor ? majorGrid : minorGrid,
      );
    }
    for (double y = 0; y <= size.height; y += step) {
      final bool isMajor = (y % 160) == 0;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        isMajor ? majorGrid : minorGrid,
      );
    }

    // 2. Building zone outlines
    for (final zone in zones) {
      _drawZoneBox(canvas, zone);
    }

    // 3. Cables, endpoint link LEDs, and port tags
    for (final link in topology.links) {
      if (visibleDeviceIds != null &&
          (!visibleDeviceIds!.contains(link.deviceAId) ||
              !visibleDeviceIds!.contains(link.deviceBId))) {
        continue;
      }

      final devA = topology.getDevice(link.deviceAId);
      final devB = topology.getDevice(link.deviceBId);
      if (devA == null || devB == null) continue;

      final Offset offset = computeLinkParallelOffset(topology, link);
      final Offset a = devA.position + offset;
      final Offset b = devB.position + offset;

      if (link.cableType == CableType.console) {
        final Paint consolePaint = Paint()
          ..color = const Color(0xFF38E8FF)
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke;
        final mid = Offset((a.dx + b.dx) / 2, min(a.dy, b.dy) - 32);
        final path = Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
        canvas.drawPath(path, consolePaint);
      } else if (link.cableType == CableType.crossOver) {
        _drawDashedLine(
          canvas,
          a,
          b,
          Paint()
            ..color = const Color(0xFFF59E0B)
            ..strokeWidth = 2.4,
        );
      } else {
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color = const Color(0xFFCBD5E1)
            ..strokeWidth = 2.4,
        );
      }

      final ledA = topology.ledStateForEndpoint(link, true);
      final ledB = topology.ledStateForEndpoint(link, false);
      _drawLinkIndicator(canvas, from: a, toward: b, state: ledA);
      _drawLinkIndicator(canvas, from: b, toward: a, state: ledB);

      final shortA = devA.getPort(link.portAName)?.shortName ?? link.portAName;
      final shortB = devB.getPort(link.portBName)?.shortName ?? link.portBName;
      _drawPortBadge(canvas, from: a, toward: b, text: shortA);
      _drawPortBadge(canvas, from: b, toward: a, text: shortB);

      if (showFaultBadges) {
        final faultTag = topology.linkFaultTag(link);
        if (faultTag != null) {
          _drawFaultBadge(canvas, center: (a + b) / 2, tag: faultTag);
        }
      }
    }
  }

  void _drawZoneBox(Canvas canvas, BlueprintZoneBox zone) {
    final Paint fill = Paint()
      ..color = zone.borderColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    canvas.drawRect(zone.rect, fill);

    final Paint stroke = Paint()
      ..color = zone.borderColor.withValues(alpha: 0.75)
      ..strokeWidth = 1.2;
    _drawDashedLine(canvas, zone.rect.topLeft, zone.rect.topRight, stroke);
    _drawDashedLine(canvas, zone.rect.topRight, zone.rect.bottomRight, stroke);
    _drawDashedLine(canvas, zone.rect.bottomRight, zone.rect.bottomLeft, stroke);
    _drawDashedLine(canvas, zone.rect.bottomLeft, zone.rect.topLeft, stroke);

    final tp = TextPainter(
      text: TextSpan(
        text: zone.label,
        style: TextStyle(
          fontFamily: 'Silkscreen',
          color: zone.borderColor.withValues(alpha: 0.95),
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, zone.rect.topLeft + const Offset(8, 6));
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    final double total = (p2 - p1).distance;
    if (total <= 0) return;
    final Offset dir = (p2 - p1) / total;
    const double dash = 8;
    const double gap = 6;
    double dist = 0;
    while (dist < total) {
      final double end = min(dist + dash, total);
      canvas.drawLine(p1 + dir * dist, p1 + dir * end, paint);
      dist += dash + gap;
    }
  }

  void _drawLinkIndicator(
    Canvas canvas, {
    required Offset from,
    required Offset toward,
    required LinkLedState state,
  }) {
    final double dist = (toward - from).distance;
    if (dist < 70) return;
    final Offset dir = (toward - from) / dist;
    final Offset center = from + dir * 38;

    final Paint borderPaint = Paint()
      ..color = const Color(0xFF090E1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    switch (state) {
      case LinkLedState.greenUp:
        final Path tri = Path()
          ..moveTo(center.dx, center.dy - 6)
          ..lineTo(center.dx + 6, center.dy + 5)
          ..lineTo(center.dx - 6, center.dy + 5)
          ..close();
        canvas.drawPath(tri, Paint()..color = const Color(0xFF22C55E));
        canvas.drawPath(tri, borderPaint);
        break;
      case LinkLedState.amberConverging:
        canvas.drawCircle(
          center,
          5,
          Paint()..color = const Color(0xFFF59E0B),
        );
        canvas.drawCircle(center, 5, borderPaint);
        break;
      case LinkLedState.redDown:
        final Path tri = Path()
          ..moveTo(center.dx, center.dy + 6)
          ..lineTo(center.dx + 6, center.dy - 5)
          ..lineTo(center.dx - 6, center.dy - 5)
          ..close();
        canvas.drawPath(tri, Paint()..color = const Color(0xFFEF4444));
        canvas.drawPath(tri, borderPaint);
        break;
      case LinkLedState.consoleCyan:
        final Rect r = Rect.fromCenter(center: center, width: 8, height: 8);
        canvas.drawRect(r, Paint()..color = const Color(0xFF38E8FF));
        canvas.drawRect(r, borderPaint);
        break;
    }
  }

  void _drawPortBadge(
    Canvas canvas, {
    required Offset from,
    required Offset toward,
    required String text,
  }) {
    final double dist = (toward - from).distance;
    if (dist < 115) return;
    final Offset dir = (toward - from) / dist;
    final Offset anchor = from + dir * 56;

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'monospace',
          color: Color(0xFFCBD5E1),
          fontSize: 8.5,
          backgroundColor: Color(0xCC090E1A),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, Offset(anchor.dx - tp.width / 2, anchor.dy - tp.height / 2));
  }

  void _drawFaultBadge(
    Canvas canvas, {
    required Offset center,
    required String tag,
  }) {
    final bool isAmber = tag == 'STP WAIT';
    final Color accent =
        isAmber ? const Color(0xFFF59E0B) : const Color(0xFFF87171);
    final Color bg =
        isAmber ? const Color(0xEB451A03) : const Color(0xEB450A0A);

    final tp = TextPainter(
      text: TextSpan(
        text: tag,
        style: TextStyle(
          fontFamily: 'Silkscreen',
          color: accent,
          fontSize: 7.0,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rect = Rect.fromCenter(
      center: center,
      width: tp.width + 10,
      height: 15,
    );
    canvas.drawRect(rect, Paint()..color = bg);
    canvas.drawRect(
      rect,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CiscoTopologyCanvasPainter oldDelegate) => true;
}

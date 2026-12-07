import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

/// Field kit drawer with item images and live counts.
class FieldKitDrawer extends StatelessWidget {
  const FieldKitDrawer({
    super.key,
    required this.straightCables,
    required this.crossCables,
    required this.hasConsoleCable,
    required this.hasSpareRouter,
    required this.onSelectTip,
  });

  final int straightCables;
  final int crossCables;
  final bool hasConsoleCable;
  final bool hasSpareRouter;
  final ValueChanged<String> onSelectTip;

  @override
  Widget build(BuildContext context) {
    return PixelHudPanel(
      padding: const EdgeInsets.all(8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            _slot('Straight', 'cable_straight', straightCables,
                'Straight-Through UTP ($straightCables): PC/Server to Switch port.'),
            _slot('Cross-over', 'cable_cross', crossCables,
                'Cross-Over UTP ($crossCables): connects Switch-to-Switch trunks.'),
            _slot('Console', 'cable_console', hasConsoleCable ? 1 : 0,
                'Rollover Console Cord: configures Cisco 2911/2960 CLI.'),
            _slot('2911', 'router_2911', hasSpareRouter ? 1 : 0,
                'Spare Cisco 2911 Router: replaces damaged BTLED gateway.'),
          ],
        ),
      ),
    );
  }

  Widget _slot(String name, String image, int count, String tip) {
    final owned = count > 0;
    return Semantics(
      button: true,
      label: '$name, $count',
      excludeSemantics: true,
      onTap: () => onSelectTip(tip),
      child: GamePressable(
        onTap: () => onSelectTip(tip),
        child: Container(
          width: 76,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: owned ? HudPalette.bgSlot : HudPalette.bgSlotMuted,
            border: Border.all(
              color: owned ? HudPalette.borderSlate : HudPalette.borderDim,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: owned ? 1 : 0.3,
                child: Image.asset(
                  'assets/sandbox/$image.png',
                  width: 48,
                  height: 40,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: HudPalette.textPrimary,
                  fontSize: 10,
                ),
              ),
              Text(
                'x$count',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: owned ? HudPalette.amber : HudPalette.textMuted,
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

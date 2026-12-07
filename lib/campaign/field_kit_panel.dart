import 'package:flutter/material.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';

class FieldKitItem {
  const FieldKitItem(this.name, this.use, this.asset);

  final String name;
  final String use;
  final String asset;
}

const fieldKitItems = [
  FieldKitItem('Straight-through', 'Links a PC or server to a switch.',
      'assets/sandbox/cable_straight.png'),
  FieldKitItem('Cross-over', 'Links two switches.',
      'assets/sandbox/cable_cross.png'),
  FieldKitItem('Console', 'Opens CLI access from a PC.',
      'assets/sandbox/cable_console.png'),
  FieldKitItem('Cisco 2911', 'Spare router.',
      'assets/sandbox/router_2911.png'),
];

class FieldKitPanel extends StatefulWidget {
  const FieldKitPanel({super.key, this.items = fieldKitItems, this.onEquip});

  /// Pass the items the player owns.
  final List<FieldKitItem> items;
  final ValueChanged<FieldKitItem>? onEquip;

  @override
  State<FieldKitPanel> createState() => _FieldKitPanelState();
}

class _FieldKitPanelState extends State<FieldKitPanel> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const Text('Your field kit is empty.');
    final index = _selected.clamp(0, widget.items.length - 1);
    final item = widget.items[index];

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < widget.items.length; i++)
                Semantics(
                  button: true,
                  selected: i == index,
                  child: Material(
                    color: NetColors.slot,
                    shape: PixelBorder(
                      side: BorderSide(
                        color: i == index ? NetColors.amber : NetColors.frame,
                      ),
                    ),
                    child: InkWell(
                      onTap: () => setState(() => _selected = i),
                      child: SizedBox(
                        width: 120,
                        height: 104,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              Expanded(
                                child: Image.asset(
                                  widget.items[i].asset,
                                  filterQuality: FilterQuality.none,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.items[i].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: NetColors.text,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(item.use, style: const TextStyle(color: NetColors.muted)),
          if (widget.onEquip != null) ...[
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => widget.onEquip!(item),
              child: const Text('Equip'),
            ),
          ],
        ],
      ),
    );
  }
}

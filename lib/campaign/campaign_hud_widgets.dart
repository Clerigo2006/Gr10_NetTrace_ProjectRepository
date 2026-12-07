import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/theme/nettrace_theme.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/pixel_frame.dart';

/// Pixel-corner replacements for the HUD widgets that live as private
/// classes in isometric_campus_screen.dart. Constructor parameters and
/// widget keys match the originals so the swap is a rename.
///
///   _CampaignObjectivePill -> CampaignObjectivePill
///   _TopRightHudBar        -> CampaignTopRightHudBar
///   _FieldKitDrawer        -> CampaignFieldKitDrawer
///   _DayPhaseBadge         -> CampaignDayPhaseChip

class CampaignDayPhaseChip extends StatelessWidget {
  const CampaignDayPhaseChip({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('hud_day_phase_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 1),
      ),
      child: Text(
        label,
        style: NetTraceText.pixel(size: 6.5, color: color, letterSpacing: 0.3),
      ),
    );
  }
}

class CampaignObjectivePill extends StatelessWidget {
  const CampaignObjectivePill({
    super.key,
    required this.controller,
    required this.maxWidth,
    required this.onStartLesson,
  });

  final OroquietaCampaignController controller;
  final double maxWidth;
  final ValueChanged<String> onStartLesson;

  @override
  Widget build(BuildContext context) {
    final String roomSlug = controller.currentMapFolder.replaceFirst(
      'rooms/',
      '',
    );
    final bool canStartHere =
        controller.currentMapFolder.startsWith('rooms/') &&
        controller.currentChapterLessonSlugs.contains(roomSlug) &&
        controller.isRoomLessonUnlocked(roomSlug) &&
        !controller.completedRoomLessons.contains(roomSlug);
    final bool showBuilding =
        controller.currentMapFolder == 'campus' &&
        controller.gateWelcomeShown &&
        !controller.isCampaignCompleted;
    final String destination = showBuilding
        ? '${controller.currentChapter.targetZone.displayName} · '
        : '';
    final tour = controller.campusTourStop;
    final bool guidedRoute =
        controller.guidedNavigationAvailable && controller.campusTourEnabled;
    final phase = controller.currentDayPhase;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: PixelFrame(
        key: const Key('hud_objective_pill'),
        fillColor: HudPalette.bgDark,
        borderColor: NetTraceColors.cyan,
        accentColor: NetTraceColors.gold,
        notchSize: 3,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (guidedRoute) ...[
              Image.asset(
                'assets/images/portraits/ping.png',
                width: 30,
                height: 34,
                filterQuality: FilterQuality.none,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        tour != null
                            ? 'PING · CAMPUS TOUR'
                            : 'CH ${controller.currentChapter.number}/12',
                        style: NetTraceText.pixel(
                          size: 9,
                          color: NetTraceColors.goldBright,
                        ),
                      ),
                      CampaignDayPhaseChip(
                        label: phase.label,
                        color: Color(phase.badgeHex),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    guidedRoute
                        ? controller.guidedNavigationPrompt
                        : '$destination${controller.currentObjectiveBannerLabel()}',
                    style: const TextStyle(
                      color: NetTraceColors.text,
                      fontSize: 13,
                      height: 1.16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (canStartHere) ...[
              const SizedBox(width: 10),
              GamePressable(
                key: const Key('hud_start_lesson_btn'),
                onTap: () => onStartLesson(roomSlug),
                child: PixelFrame(
                  fillColor: NetTraceColors.goldBright,
                  borderColor: NetTraceColors.goldDark,
                  notchSize: 2,
                  borderWidth: 1.5,
                  shadow: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Text(
                    'START LESSON',
                    style: NetTraceText.pixel(
                      size: 8,
                      color: NetTraceColors.bgDeep,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CampaignTopRightHudBar extends StatelessWidget {
  const CampaignTopRightHudBar({
    super.key,
    required this.indoors,
    required this.inWhiteRoom,
    required this.kitCount,
    required this.kitOpen,
    required this.notesBadge,
    required this.onExitToCampus,
    required this.onOpenFieldGuide,
    required this.onToggleKit,
    required this.onOpenNotes,
    required this.onOpenMenu,
  });

  final bool indoors;
  final bool inWhiteRoom;
  final int kitCount;
  final bool kitOpen;
  final String notesBadge;
  final VoidCallback onExitToCampus;
  final VoidCallback onOpenFieldGuide;
  final VoidCallback onToggleKit;
  final VoidCallback onOpenNotes;
  final VoidCallback onOpenMenu;

  Widget _divider() => Container(
    width: 2,
    height: 28,
    color: NetTraceColors.borderDim,
  );

  @override
  Widget build(BuildContext context) {
    return PixelFrame(
      fillColor: HudPalette.bgDark,
      notchSize: 3,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (indoors && !inWhiteRoom) ...[
            CampaignDockSegment(
              key: const Key('hud_exit_btn'),
              icon: PixelIconKind.exitDoor,
              label: 'EXIT',
              accentColor: NetTraceColors.cyan,
              onTap: onExitToCampus,
            ),
            _divider(),
          ],
          CampaignDockSegment(
            key: const Key('hud_field_guide_btn'),
            icon: PixelIconKind.wrench,
            label: 'FIELD GUIDE',
            accentColor: NetTraceColors.goldBright,
            fillColor: const Color(0x1FF3A833),
            onTap: onOpenFieldGuide,
          ),
          _divider(),
          CampaignDockSegment(
            key: const Key('hud_kit_toggle'),
            icon: PixelIconKind.kitBag,
            label: '$kitCount',
            accentColor: kitOpen
                ? NetTraceColors.goldBright
                : NetTraceColors.cyan,
            fillColor: kitOpen ? const Color(0x22F3A833) : null,
            tooltip: 'Field Kit',
            onTap: onToggleKit,
          ),
          _divider(),
          CampaignDockSegment(
            key: const Key('hud_notes_btn'),
            icon: PixelIconKind.notebook,
            label: notesBadge,
            accentColor: NetTraceColors.cyan,
            tooltip: 'Study Notes',
            onTap: onOpenNotes,
          ),
          _divider(),
          CampaignDockSegment(
            key: const Key('hud_menu_btn'),
            icon: PixelIconKind.menu,
            accentColor: NetTraceColors.text,
            tooltip: 'Pause Menu',
            onTap: onOpenMenu,
          ),
        ],
      ),
    );
  }
}

class CampaignDockSegment extends StatelessWidget {
  const CampaignDockSegment({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.label,
    this.fillColor,
    this.tooltip,
  });

  final PixelIconKind icon;
  final Color accentColor;
  final VoidCallback onTap;
  final String? label;
  final Color? fillColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final Widget child = GamePressable.builder(
      onTap: onTap,
      builder: (hovered, pressed) {
        final Color fg = pressed ? NetTraceColors.bgDeep : accentColor;
        final Color? bg = pressed
            ? NetTraceColors.gold
            : (fillColor ?? (hovered ? NetTraceColors.slot : null));
        return Container(
          height: 40,
          constraints: const BoxConstraints(minWidth: 40),
          padding: EdgeInsets.symmetric(horizontal: label != null ? 9 : 8),
          alignment: Alignment.center,
          color: bg,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PixelHudIcon(kind: icon, color: fg, size: 14),
              if (label != null) ...[
                const SizedBox(width: 5),
                Text(
                  label!,
                  style: NetTraceText.pixel(
                    size: 8.5,
                    color: fg,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: child) : child;
  }
}

class CampaignFieldKitDrawer extends StatelessWidget {
  const CampaignFieldKitDrawer({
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
    return PixelFrame(
      fillColor: HudPalette.bgDark,
      borderColor: NetTraceColors.cyan,
      notchSize: 3,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _KitSlot(
              icon: PixelIconKind.cableStraight,
              code: 'STR',
              count: '$straightCables',
              active: straightCables > 0,
              accent: NetTraceColors.green,
              onTap: () => onSelectTip(
                'Straight-Through UTP ($straightCables): PC/Server to Switch port.',
              ),
            ),
            const SizedBox(width: 6),
            _KitSlot(
              icon: PixelIconKind.cableCross,
              code: 'XVR',
              count: '$crossCables',
              active: crossCables > 0,
              accent: NetTraceColors.goldBright,
              onTap: () => onSelectTip(
                'Cross-Over UTP ($crossCables): connects Switch-to-Switch trunks.',
              ),
            ),
            const SizedBox(width: 6),
            _KitSlot(
              icon: PixelIconKind.cableConsole,
              code: 'CON',
              count: hasConsoleCable ? 'OK' : '0',
              active: hasConsoleCable,
              accent: NetTraceColors.cyan,
              onTap: () => onSelectTip(
                'Rollover Console Cord: configures Cisco 2911/2960 CLI.',
              ),
            ),
            const SizedBox(width: 6),
            _KitSlot(
              icon: PixelIconKind.router,
              code: '2911',
              count: hasSpareRouter ? '1' : '0',
              active: hasSpareRouter,
              accent: NetTraceColors.blue,
              onTap: () => onSelectTip(
                'Spare Cisco 2911 Router: replaces damaged BTLED gateway.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KitSlot extends StatelessWidget {
  const _KitSlot({
    required this.icon,
    required this.code,
    required this.count,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  final PixelIconKind icon;
  final String code;
  final String count;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: PixelFrame(
        fillColor: active ? NetTraceColors.slot : NetTraceColors.slotMuted,
        borderColor: active ? accent : NetTraceColors.borderDim,
        notchSize: 2,
        borderWidth: 1.5,
        shadow: false,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelHudIcon(
              kind: icon,
              color: active ? accent : NetTraceColors.border,
              size: 14,
            ),
            const SizedBox(width: 5),
            Text(
              code,
              style: NetTraceText.pixel(
                size: 8,
                color: active ? NetTraceColors.text : NetTraceColors.textMuted,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              count,
              style: NetTraceText.pixel(
                size: 8,
                color: active ? accent : NetTraceColors.border,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

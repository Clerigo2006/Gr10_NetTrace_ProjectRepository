part of 'classroom_screen.dart';

const _pixelTitle = TextStyle(
  fontFamily: 'Silkscreen',
  fontWeight: FontWeight.bold,
  fontSize: 18,
  height: 1.15,
  color: HudPalette.textPrimary,
);
const _labArt = 'assets/background_assets/NetTrace_lab_still.png';
const _boardArt = 'assets/images/cutscenes/corkboard_threads.png';

class _ClassroomTheme extends StatelessWidget {
  const _ClassroomTheme({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const scheme = ColorScheme.dark(
      primary: HudPalette.cyan,
      secondary: HudPalette.amber,
      surface: HudPalette.bgSlotMuted,
    );
    final theme = ThemeData.from(colorScheme: scheme, useMaterial3: true);
    const shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(5)),
    );
    return Theme(
      data: theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: shape,
            textStyle: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape: shape,
            side: const BorderSide(color: HudPalette.borderSlate),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: HudPalette.bgSlot,
          border: OutlineInputBorder(),
        ),
      ),
      child: DefaultTextStyle(style: theme.textTheme.bodyMedium!, child: child),
    );
  }
}

class _PanelHeading extends StatelessWidget {
  const _PanelHeading({
    required this.title,
    required this.icon,
    required this.action,
  });
  final String title;
  final PixelIconKind icon;
  final Widget action;

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: const BoxDecoration(
      color: Color(0xFF13203A),
      border: Border(
        bottom: BorderSide(color: Color(0xFF2B3B56), width: 2),
      ),
    ),
    child: Row(
      children: [
        action,
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PixelHudIcon(kind: icon, color: HudPalette.amber, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _pixelTitle.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 36),
      ],
    ),
  );
}

class _BoardRailHeader extends StatelessWidget {
  const _BoardRailHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 8, 3),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Color(0xFF1E2C44), width: 1),
          bottom: BorderSide(color: Color(0xFF1E2C44), width: 1),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: HudPalette.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BoardRailTab extends StatelessWidget {
  const _BoardRailTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF16283A) : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: selected ? accent : Colors.transparent,
              width: 4,
            ),
            bottom: const BorderSide(color: Color(0xFF1E2C44), width: 1),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: selected ? accent : HudPalette.textMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFFCBD5E1),
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardRailAction extends StatelessWidget {
  const _BoardRailAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Color(0xFF1E2C44), width: 1),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: HudPalette.cyan),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardMessage extends StatelessWidget {
  const _BoardMessage({
    required this.instructor,
    required this.message,
    this.action,
  });
  final bool instructor;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: PixelHudPanel(
          fillColor: const Color(0xFF132337),
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 82,
                width: double.infinity,
                child: Image.asset(
                  instructor ? _labArt : _boardArt,
                  fit: BoxFit.cover,
                  alignment: instructor
                      ? Alignment.center
                      : const Alignment(0, -0.35),
                  filterQuality: FilterQuality.none,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              if (action != null) ...[const SizedBox(height: 6), action!],
            ],
          ),
        ),
      ),
    ),
  );
}

class _TaskNotice extends StatelessWidget {
  const _TaskNotice({
    required this.task,
    required this.attempt,
    required this.instructor,
    required this.onOpen,
    this.onEdit,
    this.onDelete,
  });
  final ClassroomTask task;
  final TaskAttempt? attempt;
  final bool instructor;
  final VoidCallback onOpen;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final count = task.questions.length;
    final action = instructor
        ? 'View scores'
        : attempt == null
        ? 'Open task'
        : attempt!.answers == null
        ? 'Continue task'
        : 'Review task';
    final accent = instructor
        ? HudPalette.cyan
        : attempt?.answers != null
        ? HudPalette.green
        : HudPalette.amber;
    final kindLabel = switch (task.kind) {
      ClassroomTaskKind.quiz => 'QUIZ',
      ClassroomTaskKind.npcMission => 'NPC ASSIGNMENT · '
          '${FlameSpriteRegistry.infoFor(task.targetNpcId ?? 'unknown').displayName}',
      ClassroomTaskKind.ciscoLab => 'CISCO LAB',
    };
    final statusLabel = instructor
        ? ''
        : attempt == null
        ? 'Available'
        : attempt!.answers == null
        ? 'Accepted'
        : 'Submitted';
    return GamePressFeedback(
      child: Semantics(
        button: true,
        child: Material(
          color: const Color(0xFF111C30),
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: Color(0xFF2B3B56), width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Row(
              children: [
                Container(width: 4, height: 74, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B1220),
                            border: Border.all(
                              color: const Color(0xFF3B4D6B),
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            switch (task.kind) {
                              ClassroomTaskKind.quiz => Icons.quiz_outlined,
                              ClassroomTaskKind.npcMission =>
                                Icons.person_pin_circle_outlined,
                              ClassroomTaskKind.ciscoLab => Icons.router_outlined,
                            },
                            color: accent,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    kindLabel,
                                    style: TextStyle(
                                      fontFamily: 'Silkscreen',
                                      fontSize: 9,
                                      color: accent,
                                    ),
                                  ),
                                  Text(
                                    '$count ${count == 1 ? 'question' : 'questions'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: HudPalette.textMuted,
                                    ),
                                  ),
                                  if (statusLabel.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: attempt?.answers != null
                                            ? const Color(0xFF1A4D2E)
                                            : const Color(0xFF16283A),
                                        border: Border.all(
                                          color: attempt?.answers != null
                                              ? HudPalette.green
                                              : const Color(0xFF3B4D6B),
                                        ),
                                      ),
                                      child: Text(
                                        statusLabel,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 10,
                                          color: attempt?.answers != null
                                              ? HudPalette.green
                                              : HudPalette.textPrimary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (instructor && (onEdit != null || onDelete != null)) ...[
                          if (onEdit != null)
                            IconButton(
                              tooltip: 'Edit task',
                              onPressed: onEdit,
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 17,
                                color: HudPalette.amber,
                              ),
                            ),
                          if (onDelete != null)
                            IconButton(
                              tooltip: 'Delete task',
                              onPressed: onDelete,
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 17,
                                color: Color(0xFFF87171),
                              ),
                            ),
                          const SizedBox(width: 4),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16283A),
                            border: Border.all(color: accent, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                action,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                              Icon(Icons.chevron_right, size: 15, color: accent),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

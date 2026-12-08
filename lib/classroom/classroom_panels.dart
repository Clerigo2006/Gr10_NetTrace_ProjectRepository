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
    // Same rounded inputs, buttons, and radios as the rest of the app.
    final theme = NetTraceTheme.apply(
      ThemeData.from(colorScheme: scheme, useMaterial3: true),
    );
    return Theme(
      data: theme,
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
      color: NetTraceColors.panel,
      border: Border(
        bottom: BorderSide(color: NetTraceColors.rule, width: 2),
      ),
    ),
    child: Row(
      children: [
        action,
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PixelHudIcon(kind: icon, color: NetTraceColors.gold, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _pixelTitle.copyWith(
                    fontSize: 15,
                    color: NetTraceColors.gold,
                  ),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: NetTraceText.label(
          size: 8,
          color: NetTraceColors.mutedDeep,
          letterSpacing: 0.6,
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: GamePressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? NetTraceColors.navyRaised : Colors.transparent,
            borderRadius: const BorderRadius.all(Radius.circular(9)),
            border: Border.all(
              color: selected ? NetTraceColors.gold : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? accent : NetTraceColors.muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NetTraceText.label(
                    size: 10,
                    color: selected ? Colors.white : NetTraceColors.body,
                    weight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: GamePressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(9)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 15, color: NetTraceColors.cyan),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NetTraceText.label(
                    size: 10,
                    color: NetTraceColors.body,
                    weight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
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
          fillColor: NetTraceColors.navy,
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 82,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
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
    final submitted = attempt?.answers != null;
    final accent = instructor
        ? NetTraceColors.cyan
        : submitted
        ? NetTraceColors.success
        : NetTraceColors.gold;
    final kindLabel = switch (task.kind) {
      ClassroomTaskKind.quiz => 'QUIZ',
      ClassroomTaskKind.npcMission => 'NPC ASSIGNMENT · '
          '${FlameSpriteRegistry.infoFor(task.targetNpcId ?? 'unknown').displayName}',
      ClassroomTaskKind.ciscoLab => 'CISCO LAB',
    };
    final statusLabel = instructor
        ? (!task.isOpen
              ? 'Closed'
              : task.isPastDue
              ? 'Past due'
              : '')
        : submitted
        ? (attempt!.isGraded
              ? 'Graded ${attempt!.instructorScore}/${task.questions.length}'
              : 'Submitted')
        : !task.isOpen
        ? 'Closed'
        : task.isPastDue
        ? 'Past due'
        : attempt == null
        ? 'Available'
        : 'Accepted';
    return GamePressFeedback(
      child: Semantics(
        button: true,
        child: Material(
          color: NetTraceColors.navy,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            side: BorderSide(color: NetTraceColors.slateSoft, width: 1.5),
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
                            color: NetTraceColors.panelDeep,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(8),
                            ),
                            border: Border.all(
                              color: NetTraceColors.slateSoft,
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
                                style: NetTraceText.label(size: 11),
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
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: submitted
                                            ? NetTraceColors.successFill
                                            : NetTraceColors.navyRaised,
                                        borderRadius: const BorderRadius.all(
                                          Radius.circular(6),
                                        ),
                                        border: Border.all(
                                          color: submitted
                                              ? NetTraceColors.success
                                              : NetTraceColors.slateSoft,
                                        ),
                                      ),
                                      child: Text(
                                        statusLabel,
                                        style: TextStyle(
                                          fontFamily: 'Silkscreen',
                                          fontWeight: FontWeight.w700,
                                          fontSize: 8,
                                          color: submitted
                                              ? NetTraceColors.success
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
                                color: NetTraceColors.gold,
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
                                color: NetTraceColors.danger,
                              ),
                            ),
                          const SizedBox(width: 4),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: NetTraceColors.navyRaised,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(8),
                            ),
                            border: Border.all(color: accent, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                action,
                                style: TextStyle(
                                  fontFamily: 'Silkscreen',
                                  fontSize: 9,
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

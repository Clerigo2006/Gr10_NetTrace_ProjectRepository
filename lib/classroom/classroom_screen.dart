import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/classroom/classroom_repository.dart';
import 'package:nettrace_development/flame/flame_sprite_registry.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/nettrace_theme.dart';

part 'classroom_panels.dart';

Widget _buttonFeedback(Widget child, {required bool enabled}) =>
    GamePressFeedback(enabled: enabled, child: child);

String _classroomActionError(
  Object error,
  StackTrace stackTrace, {
  required String action,
}) {
  debugPrint('Classroom action "$action" failed: $error\n$stackTrace');
  if (error is FirebaseException) {
    return switch (error.code) {
      'unavailable' || 'deadline-exceeded' =>
        'Network connection lost. Check your connection and retry.',
      'permission-denied' =>
        'Your account cannot $action. Ask your instructor for access.',
      'unauthenticated' => 'Your sign-in expired. Sign in again, then retry.',
      'not-found' => 'Classroom or task not found. Check the code, then retry.',
      _ => 'Could not $action. Try again.',
    };
  }
  return 'Could not $action. Try again.';
}

Future<void> showCampusBulletin(
  BuildContext context, {
  ClassroomRepository repository = const FirestoreClassroomRepository(),
}) => showGameDialog<void>(
  context: context,
  useSafeArea: false,
  builder: (_) => _ClassroomDialog(
    title: 'Campus Bulletin',
    bulletin: true,
    child: _ClassroomBoard(repository: repository, instructor: false),
  ),
);

Future<void> showNpcTaskQuestions({
  required BuildContext context,
  required String npcId,
  ClassroomRepository repository = const FirestoreClassroomRepository(),
}) async {
  if (!repository.signedIn) return;
  try {
    final room = await repository.activeClassroom(instructor: false);
    if (room == null || !context.mounted) return;
    final tasks = await repository.tasks(room.code);
    for (final task in tasks.where(
      (task) =>
          task.kind == ClassroomTaskKind.npcMission &&
          task.targetNpcId == npcId,
    )) {
      final attempt = await repository.attempt(room.code, task.id);
      if (!context.mounted) return;
      if (attempt == null || attempt.answers != null) continue;
      await showGameDialog<void>(
        context: context,
        builder: (_) => _PlayerTaskDialog(
          repository: repository,
          room: room,
          task: task,
          npcEncounter: true,
        ),
      );
      if (!context.mounted) return;
    }
  } catch (error, stackTrace) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _classroomActionError(
            error,
            stackTrace,
            action: 'load tasks for this NPC',
          ),
        ),
      ),
    );
  }
}

class InstructorScreen extends StatelessWidget {
  const InstructorScreen({
    super.key,
    this.repository = const FirestoreClassroomRepository(),
  });

  final ClassroomRepository repository;

  @override
  Widget build(BuildContext context) => _ClassroomTheme(
    child: Scaffold(
      backgroundColor: const Color(0xFF0D1526),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(_labArt, fit: BoxFit.cover, excludeFromSemantics: true),
          const ColoredBox(color: Color(0xEB0D1526)),
          SafeArea(
            maintainBottomViewPadding: true,
            child: GameEntrance(
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    if (MediaQuery.of(context).viewInsets.bottom <= 60)
                      _PanelHeading(
                      title: 'Instructor Mode',
                      icon: PixelIconKind.monitor,
                      action: Navigator.canPop(context)
                          ? GamePressable(
                              onTap: () => Navigator.of(context).maybePop(),
                              child: Container(
                                width: 32,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.all(Radius.circular(9)),
                                  color: const Color(0xFF0B1220),
                                  border: Border.all(
                                    color: const Color(0xFF3B4D6B),
                                    width: 1.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.chevron_left,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            )
                          : const SizedBox(width: 32),
                    ),
                    Expanded(
                      child: NetTraceAppState.instance.canAccessInstructorMode
                          ? _ClassroomBoard(
                              repository: repository,
                              instructor: true,
                            )
                          : Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 420),
                                child: Container(
                                  margin: const EdgeInsets.all(20),
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF141C2E),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: HudPalette.cyan,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.lock_outline,
                                        color: HudPalette.amber,
                                        size: 36,
                                      ),
                                      const SizedBox(height: 12),
                                      const Text(
                                        'INSTRUCTOR ACCESS ONLY',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Silkscreen',
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Student and Guest accounts cannot open Instructor Mode. Use Join Class on the Campus Board instead.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Color(0xFFCBD5E1),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.of(context).maybePop(),
                                        child: const Text('BACK'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ClassroomDialog extends StatelessWidget {
  const _ClassroomDialog({
    required this.title,
    required this.child,
    this.bulletin = false,
    this.icon = PixelIconKind.notebook,
  });

  final String title;
  final Widget child;
  final bool bulletin;
  final PixelIconKind icon;

  @override
  Widget build(BuildContext context) => _ClassroomTheme(
    child: Dialog.fullscreen(
      backgroundColor: const Color(0xFF0D1526),
      child: SafeArea(
        maintainBottomViewPadding: true,
        child: Material(
          color: const Color(0xFF0D1526),
          child: Column(
            children: [
              _PanelHeading(
                title: title,
                icon: icon,
                action: _buttonFeedback(
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.chevron_left,
                      color: Colors.white,
                    ),
                  ),
                  enabled: true,
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ClassroomBoard extends StatefulWidget {
  const _ClassroomBoard({required this.repository, required this.instructor});

  final ClassroomRepository repository;
  final bool instructor;

  @override
  State<_ClassroomBoard> createState() => _ClassroomBoardState();
}

enum _TaskFilter { all, quiz, npc, cisco }

class _ClassroomBoardState extends State<_ClassroomBoard> {
  ClassroomRepository get _repository => widget.repository;
  Future<
    ({
      Classroom? room,
      List<ClassroomTask> tasks,
      List<TaskAttempt?> attempts,
      List<ClassroomAnnouncement> announcements,
    })
  >?
  _board;
  _TaskFilter _filter = _TaskFilter.all;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (_repository.signedIn) _board = _load();
  }

  Future<
    ({
      Classroom? room,
      List<ClassroomTask> tasks,
      List<TaskAttempt?> attempts,
      List<ClassroomAnnouncement> announcements,
    })
  >
  _load() async {
    final room = await _repository.activeClassroom(
      instructor: widget.instructor,
    );
    if (room == null) {
      return (
        room: null,
        tasks: <ClassroomTask>[],
        attempts: <TaskAttempt?>[],
        announcements: <ClassroomAnnouncement>[],
      );
    }
    final tasks = await _repository.tasks(room.code);
    List<ClassroomAnnouncement> notices = const [];
    try {
      notices = await _repository.announcements(room.code);
    } catch (_) {
      notices = const [];
    }
    final attempts = widget.instructor
        ? List<TaskAttempt?>.filled(tasks.length, null)
        : await Future.wait(
            tasks.map((task) => _repository.attempt(room.code, task.id)),
          );
    return (room: room, tasks: tasks, attempts: attempts, announcements: notices);
  }

  void _refresh() => setState(() {
    _board = _load();
  });

  Future<void> _chooseClassroom() async {
    final changed = await showGameDialog<bool>(
      context: context,
      builder: (_) => _ClassroomEntry(
        repository: _repository,
        instructor: widget.instructor,
      ),
    );
    if (changed == true && mounted) _refresh();
  }

  Future<void> _publish(
    Classroom room,
    List<ClassroomTask> existingTasks,
  ) async {
    final published = await showGameDialog<bool>(
      context: context,
      builder: (_) => _TaskEditor(
        repository: _repository,
        room: room,
        existingTitles: {
          for (final item in existingTasks) item.title.trim().toLowerCase(),
        },
      ),
    );
    if (published == true && mounted) _refresh();
  }

  Future<void> _editTask(
    Classroom room,
    ClassroomTask task,
    List<ClassroomTask> existingTasks,
  ) async {
    try {
      final answerKey = await _repository.taskAnswerKey(room.code, task.id);
      if (!mounted) return;
      final updated = await showGameDialog<bool>(
        context: context,
        builder: (_) => _TaskEditor(
          repository: _repository,
          room: room,
          initialTask: task,
          initialAnswerKey: answerKey,
          existingTitles: {
            for (final item in existingTasks)
              if (item.id != task.id) item.title.trim().toLowerCase(),
          },
        ),
      );
      if (updated == true && mounted) _refresh();
    } catch (error, stackTrace) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _classroomActionError(
              error,
              stackTrace,
              action: 'load the task for editing',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _openReports(Classroom room, List<ClassroomTask> tasks) =>
      showGameDialog<void>(
        context: context,
        builder: (_) => _InstructorReportDialog(
          repository: _repository,
          room: room,
          tasks: tasks,
        ),
      );

  Future<void> _openAuditLog(Classroom room) => showGameDialog<void>(
        context: context,
        builder: (_) => _AuditLogDialog(repository: _repository, room: room),
      );

  Future<void> _postAnnouncement(Classroom room) async {
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    final posted = await showGameDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HudPalette.bgSlot,
        title: Text(
          'Post announcement',
          style: _pixelTitle.copyWith(fontSize: 14),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Notice title'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: msgCtrl,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(labelText: 'Message'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Post'),
          ),
        ],
      ),
    );
    final title = titleCtrl.text.trim();
    final message = msgCtrl.text.trim();
    titleCtrl.dispose();
    msgCtrl.dispose();
    if (posted != true || title.isEmpty || message.isEmpty || !mounted) return;
    try {
      await _repository.postAnnouncement(
        room.code,
        title: title,
        message: message,
      );
      if (mounted) _refresh();
    } catch (error, stackTrace) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _classroomActionError(
              error,
              stackTrace,
              action: 'post the announcement',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _deleteAnnouncement(
    Classroom room,
    ClassroomAnnouncement item,
  ) async {
    try {
      await _repository.deleteAnnouncement(room.code, item.id);
      if (mounted) _refresh();
    } catch (error, stackTrace) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _classroomActionError(
              error,
              stackTrace,
              action: 'delete the announcement',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _deleteTask(Classroom room, ClassroomTask task) async {
    final confirmed = await showGameConfirmDialog(
      context: context,
      title: 'Delete task?',
      message: 'Delete ${task.title} and all student attempts for this task?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await _repository.deleteTask(room.code, task.id);
      ActivityLogService.instance.recordAudit(
        action: 'task_delete',
        actor: 'instructor',
        target: room.code,
        details: 'Deleted task "${task.title}"',
      );
      if (mounted) _refresh();
    } catch (error, stackTrace) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _classroomActionError(
              error,
              stackTrace,
              action: 'delete the task',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _manageMembers(Classroom room) => showGameDialog<void>(
    context: context,
    builder: (_) => _ClassroomDialog(
      title: 'STUDENT ACCESS',
      child: _MemberList(repository: _repository, room: room),
    ),
  );

  Future<void> _leaveClassroom(Classroom room) async {
    final confirmed = await showGameConfirmDialog(
      context: context,
      title: 'Leave classroom?',
      message: 'You will lose access to ${room.name} tasks until you join again.',
      confirmLabel: 'Leave',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await _repository.leaveClassroom(room.code);
      if (mounted) _refresh();
    } catch (error, stackTrace) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _classroomActionError(
              error,
              stackTrace,
              action: 'leave the classroom',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_repository.signedIn) {
      return _BoardMessage(
        instructor: widget.instructor,
        message: 'Sign in to use classroom tasks.',
      );
    }
    return FutureBuilder(
      future: _board,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _Loading();
        }
        if (snapshot.hasError) return _LoadError(onRetry: _refresh);
        final room = snapshot.data?.room;
        if (room == null) {
          return _BoardMessage(
            instructor: widget.instructor,
            message: widget.instructor
                ? 'Create a classroom to post tasks and check player scores.'
                : 'Enter the code from your instructor to see your tasks.',
            action: _buttonFeedback(
              FilledButton(
                onPressed: _chooseClassroom,
                child: Text(
                  widget.instructor
                      ? 'Create classroom'
                      : 'Join with class code',
                ),
              ),
              enabled: true,
            ),
          );
        }
        final tasks = snapshot.data!.tasks;
        final attempts = snapshot.data!.attempts;
        final announcements = snapshot.data!.announcements;
        final activeTaskCount = attempts
            .where((attempt) => attempt != null && attempt.answers == null)
            .length;
        final normalizedQuery = _searchQuery.trim().toLowerCase();
        final filteredIndices = <int>[
          for (var i = 0; i < tasks.length; i++)
            if ((_filter == _TaskFilter.all ||
                    (_filter == _TaskFilter.quiz &&
                        tasks[i].kind == ClassroomTaskKind.quiz) ||
                    (_filter == _TaskFilter.npc &&
                        tasks[i].kind == ClassroomTaskKind.npcMission) ||
                    (_filter == _TaskFilter.cisco &&
                        tasks[i].kind == ClassroomTaskKind.ciscoLab)) &&
                (normalizedQuery.isEmpty ||
                    tasks[i].title.toLowerCase().contains(normalizedQuery) ||
                    tasks[i].instructions.toLowerCase().contains(
                      normalizedQuery,
                    )))
              i,
        ];
        final accent = widget.instructor ? HudPalette.cyan : HudPalette.amber;

        return LayoutBuilder(
          builder: (context, constraints) {
            final railWidth = constraints.maxWidth < 520 ? 148.0 : 184.0;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left Minecraft-style sidebar rail
                Container(
                  width: railWidth,
                  decoration: const BoxDecoration(
                    color: Color(0xFF090E1A),
                    border: Border(
                      right: BorderSide(color: Color(0xFF2B3B56), width: 2),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // World/Room preview card + primary CTA (CREATE NEW WORLD style)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: 46,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    widget.instructor ? _labArt : _boardArt,
                                    fit: BoxFit.cover,
                                    filterQuality: FilterQuality.none,
                                    excludeFromSemantics: true,
                                  ),
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0x33090E1A),
                                          Color(0xE6090E1A),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 6,
                                    right: 6,
                                    bottom: 5,
                                    child: Text(
                                      room.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _pixelTitle.copyWith(fontSize: 11),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (widget.instructor) ...[
                              _buttonFeedback(
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: () => _publish(room, tasks),
                                    child: const Text('New task'),
                                  ),
                                ),
                                enabled: true,
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.all(Radius.circular(9)),
                                  color: const Color(0xFF101A2C),
                                  border: Border.all(
                                    color: const Color(0xFF2B3B56),
                                  ),
                                ),
                                child: SelectableText(
                                  'Class code  ${room.code}',
                                  style: const TextStyle(
                                    color: HudPalette.blue,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ] else
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.all(Radius.circular(9)),
                                  color: const Color(0xFF101A2C),
                                  border: Border.all(
                                    color: const Color(0xFF2B3B56),
                                  ),
                                ),
                                child: Text(
                                  'Active tasks: $activeTaskCount / ${tasks.length}',
                                  style: const TextStyle(
                                    color: HudPalette.amber,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const _BoardRailHeader(label: 'Tasks'),
                      _BoardRailTab(
                        icon: Icons.list_alt,
                        label: 'All (${tasks.length})',
                        selected: _filter == _TaskFilter.all,
                        accent: accent,
                        onTap: () => setState(() => _filter = _TaskFilter.all),
                      ),
                      _BoardRailTab(
                        icon: Icons.quiz_outlined,
                        label: 'Quizzes',
                        selected: _filter == _TaskFilter.quiz,
                        accent: accent,
                        onTap: () => setState(() => _filter = _TaskFilter.quiz),
                      ),
                      _BoardRailTab(
                        icon: Icons.person_pin_circle_outlined,
                        label: 'NPC Tasks',
                        selected: _filter == _TaskFilter.npc,
                        accent: accent,
                        onTap: () => setState(() => _filter = _TaskFilter.npc),
                      ),
                      _BoardRailTab(
                        icon: Icons.router_outlined,
                        label: 'Cisco Labs',
                        selected: _filter == _TaskFilter.cisco,
                        accent: accent,
                        onTap: () =>
                            setState(() => _filter = _TaskFilter.cisco),
                      ),
                      const _BoardRailHeader(label: 'Classroom'),
                      if (widget.instructor) ...[
                        _BoardRailAction(
                          icon: Icons.group_outlined,
                          label: 'Manage access',
                          onTap: () => _manageMembers(room),
                        ),
                        _BoardRailAction(
                          icon: Icons.assessment_outlined,
                          label: 'Reports',
                          onTap: () => _openReports(room, tasks),
                        ),
                        _BoardRailAction(
                          icon: Icons.history,
                          label: 'Activity log',
                          onTap: () => _openAuditLog(room),
                        ),
                        _BoardRailAction(
                          icon: Icons.copy,
                          label: 'Copy code',
                          onTap: () async {
                            await Clipboard.setData(
                              ClipboardData(text: room.code),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Class code copied.'),
                                ),
                              );
                            }
                          },
                        ),
                      ] else ...[
                        _BoardRailAction(
                          icon: Icons.swap_horiz,
                          label: 'Switch classroom',
                          onTap: _chooseClassroom,
                        ),
                        _BoardRailAction(
                          icon: Icons.exit_to_app,
                          label: 'Leave classroom',
                          onTap: () => _leaveClassroom(room),
                        ),
                      ],
                      _BoardRailAction(
                        icon: Icons.refresh,
                        label: 'Refresh',
                        onTap: _refresh,
                      ),
                    ],
                  ),
                ),
              ),
                // Right task list pane
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    children: [
                      Container(
                        padding: const EdgeInsets.only(bottom: 8),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: Color(0xFF2B3B56),
                              width: 1.5,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.instructor
                                    ? 'Posted tasks · ${tasks.length}'
                                    : 'Posted · ${tasks.length}    Active · $activeTaskCount',
                                style: _pixelTitle.copyWith(
                                  fontSize: 12,
                                  color: accent,
                                ),
                              ),
                            ),
                            if (widget.instructor)
                              TextButton.icon(
                                onPressed: () => _postAnnouncement(room),
                                icon: const Icon(
                                  Icons.campaign_outlined,
                                  size: 16,
                                  color: NetTraceColors.gold,
                                ),
                                label: const Text(
                                  'Post notice',
                                  style: TextStyle(
                                    fontFamily: 'Silkscreen',
                                    fontSize: 9.5,
                                    color: NetTraceColors.gold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Search tasks',
                          prefixIcon: Icon(Icons.search, size: 18),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (announcements.isNotEmpty) ...[
                        for (final item in announcements)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.all(
                                Radius.circular(9),
                              ),
                              color: const Color(0xFF14213A),
                              border: Border.all(
                                color: NetTraceColors.gold,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.campaign_outlined,
                                  color: NetTraceColors.gold,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: NetTraceText.label(
                                          size: 10.5,
                                          color: NetTraceColors.gold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.message,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                if (widget.instructor)
                                  IconButton(
                                    tooltip: 'Delete notice',
                                    onPressed: () =>
                                        _deleteAnnouncement(room, item),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 17,
                                      color: NetTraceColors.danger,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                      if (filteredIndices.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(Radius.circular(9)),
                            color: const Color(0xFF111C30),
                            border: Border.all(
                              color: const Color(0xFF2B3B56),
                              width: 1.5,
                            ),
                          ),
                          child: const Text(
                            'No tasks posted.',
                            style: TextStyle(color: HudPalette.textMuted),
                          ),
                        ),
                      for (final index in filteredIndices)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _TaskNotice(
                            task: tasks[index],
                            attempt: attempts[index],
                            instructor: widget.instructor,
                            onEdit: widget.instructor
                                ? () => _editTask(room, tasks[index], tasks)
                                : null,
                            onDelete: widget.instructor
                                ? () => _deleteTask(room, tasks[index])
                                : null,
                            onOpen: () async {
                              await showGameDialog<void>(
                                context: context,
                                builder: (_) => widget.instructor
                                    ? _ScoreDialog(
                                        repository: _repository,
                                        room: room,
                                        task: tasks[index],
                                      )
                                    : _PlayerTaskDialog(
                                        repository: _repository,
                                        room: room,
                                        task: tasks[index],
                                      ),
                              );
                              if (mounted && !widget.instructor) _refresh();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _MemberList extends StatefulWidget {
  const _MemberList({required this.repository, required this.room});

  final ClassroomRepository repository;
  final Classroom room;

  @override
  State<_MemberList> createState() => _MemberListState();
}

class _MemberListState extends State<_MemberList> {
  late Future<List<ClassroomMember>> _members;
  String? _error;
  String _memberQuery = '';

  @override
  void initState() {
    super.initState();
    _members = widget.repository.members(widget.room.code);
  }

  Future<void> _remove(ClassroomMember member) async {
    final confirmed = await showGameConfirmDialog(
      context: context,
      title: 'Remove student access?',
      message: '${member.nickname} will lose access to this classroom.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.repository.removeMember(widget.room.code, member.uid);
      ActivityLogService.instance.recordAudit(
        action: 'member_remove',
        actor: 'instructor',
        target: widget.room.code,
        details: 'Removed student access for ${member.nickname}',
      );
      if (!mounted) return;
      setState(() {
        _error = null;
        _members = widget.repository.members(widget.room.code);
      });
    } catch (error, stackTrace) {
      if (!mounted) return;
      setState(() {
        _error = _classroomActionError(
          error,
          stackTrace,
          action: 'remove the student',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<ClassroomMember>>(
    future: _members,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const _Loading();
      }
      if (snapshot.hasError) {
        return _LoadError(
          onRetry: () {
            setState(
              () => _members = widget.repository.members(widget.room.code),
            );
          },
        );
      }
      final members = snapshot.data ?? const <ClassroomMember>[];
      if (members.isEmpty) return const Text('No students have joined yet.');
      final query = _memberQuery.trim().toLowerCase();
      final filteredMembers = query.isEmpty
          ? members
          : members
              .where(
                (member) =>
                    member.nickname.toLowerCase().contains(query) ||
                    member.uid.toLowerCase().contains(query),
              )
              .toList(growable: false);
      return Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              onChanged: (value) => setState(() => _memberQuery = value),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Search students',
                prefixIcon: Icon(Icons.search, size: 18),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFF87171)),
                ),
              ),
            Expanded(
              child: filteredMembers.isEmpty
                  ? const Center(child: Text('No matching students.'))
                  : ListView.builder(
                      itemCount: filteredMembers.length,
                      itemBuilder: (context, index) {
                        final member = filteredMembers[index];
                        final suffix = member.uid.length > 6
                            ? member.uid.substring(member.uid.length - 6)
                            : member.uid;
                        return ListTile(
                          title: Text(member.nickname),
                          subtitle: Text('Account …$suffix'),
                          trailing: TextButton(
                            onPressed: () => _remove(member),
                            child: const Text('Remove'),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
    },
  );
}

class _ClassroomEntry extends StatefulWidget {
  const _ClassroomEntry({required this.repository, required this.instructor});

  final ClassroomRepository repository;
  final bool instructor;

  @override
  State<_ClassroomEntry> createState() => _ClassroomEntryState();
}

class _ClassroomEntryState extends State<_ClassroomEntry> {
  String _input = '';
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    if (_busy) return;
    final value = _input.trim();
    if (widget.instructor
        ? value.isEmpty
        : !RegExp(r'^[0-9a-fA-F]{12}$').hasMatch(value)) {
      setState(
        () => _error = widget.instructor
            ? 'Enter a classroom name.'
            : 'Enter the 12-character class code.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (widget.instructor) {
        await widget.repository.createClassroom(value);
      } else {
        await widget.repository.joinClassroom(value.toUpperCase());
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error, stackTrace) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _classroomActionError(
            error,
            stackTrace,
            action: widget.instructor
                ? 'create the classroom'
                : 'join this classroom',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _ClassroomDialog(
    title: widget.instructor ? 'Create classroom' : 'Join classroom',
    child: ListView(
      children: [
        TextField(
          enabled: !_busy,
          maxLength: widget.instructor ? 60 : 12,
          textCapitalization: widget.instructor
              ? TextCapitalization.words
              : TextCapitalization.characters,
          onChanged: (value) => _input = value,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: widget.instructor ? 'Classroom name' : 'Class code',
            errorText: _error,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: _buttonFeedback(
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy ? 'Connecting…' : (widget.instructor ? 'Create' : 'Join'),
              ),
            ),
            enabled: !_busy,
          ),
        ),
      ],
    ),
  );
}

class _QuestionDraft {
  _QuestionDraft({
    this.prompt = '',
    List<String>? options,
    this.correct,
  }) : options = options != null && options.length == 4
            ? List<String>.from(options)
            : List.filled(4, '');

  String prompt;
  final List<String> options;
  int? correct;

  bool get complete =>
      prompt.trim().isNotEmpty &&
      options.every((option) => option.trim().isNotEmpty) &&
      options.map((option) => option.trim().toLowerCase()).toSet().length ==
          4 &&
      correct != null;
}

class _TaskEditor extends StatefulWidget {
  const _TaskEditor({
    required this.repository,
    required this.room,
    this.initialTask,
    this.initialAnswerKey,
    this.existingTitles = const <String>{},
  });

  final ClassroomRepository repository;
  final Classroom room;
  final ClassroomTask? initialTask;
  final List<int>? initialAnswerKey;
  final Set<String> existingTitles;

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  late String _title;
  late String _instructions;
  late ClassroomTaskKind _kind;
  String? _targetNpcId;
  late bool _isOpen;
  int? _dueAtMs;
  late final List<_QuestionDraft> _questions;
  String? _error;
  bool _busy = false;

  bool get _editing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTask;
    final key = widget.initialAnswerKey ?? const <int>[];
    if (initial == null) {
      _title = '';
      _instructions = '';
      _kind = ClassroomTaskKind.quiz;
      _targetNpcId = null;
      _isOpen = true;
      _dueAtMs = null;
      _questions = [_QuestionDraft()];
    } else {
      _title = initial.title;
      _instructions = initial.instructions;
      _kind = initial.kind;
      _targetNpcId = initial.targetNpcId;
      _isOpen = initial.isOpen;
      _dueAtMs = initial.dueAtMs;
      _questions = [
        for (var i = 0; i < initial.questions.length; i++)
          _QuestionDraft(
            prompt: initial.questions[i].prompt,
            options: initial.questions[i].options,
            correct: i < key.length ? key[i] : null,
          ),
      ];
      if (_questions.isEmpty) _questions.add(_QuestionDraft());
    }
  }

  Future<void> _publish() async {
    if (_busy) return;
    final trimmedTitle = _title.trim();
    if (trimmedTitle.isNotEmpty &&
        widget.existingTitles.contains(trimmedTitle.toLowerCase())) {
      setState(
        () => _error = 'A task with this title already exists in this classroom.',
      );
      return;
    }
    final promptSet = _questions
        .map((question) => question.prompt.trim().toLowerCase())
        .where((prompt) => prompt.isNotEmpty)
        .toSet();
    if (promptSet.length != _questions.length &&
        _questions.every((question) => question.prompt.trim().isNotEmpty)) {
      setState(() => _error = 'Each question must have a unique prompt.');
      return;
    }
    if (trimmedTitle.isEmpty ||
        !_questions.every((question) => question.complete) ||
        (_kind == ClassroomTaskKind.npcMission && _targetNpcId == null) ||
        (_kind == ClassroomTaskKind.ciscoLab && _instructions.trim().isEmpty)) {
      setState(
        () => _error = switch (_kind) {
          ClassroomTaskKind.npcMission when _targetNpcId == null =>
            'Choose the NPC who will give this task.',
          ClassroomTaskKind.ciscoLab when _instructions.trim().isEmpty =>
            'Add lab instructions before publishing.',
          _ => 'Enter a title, four distinct options for each question, and an answer key.',
        },
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final task = ClassroomTask(
        widget.initialTask?.id ?? '',
        _title.trim(),
        _instructions.trim(),
        [
          for (final question in _questions)
            TaskQuestion(
              question.prompt.trim(),
              question.options.map((option) => option.trim()).toList(),
            ),
        ],
        kind: _kind,
        targetNpcId: _targetNpcId,
        dueAtMs: _dueAtMs,
        isOpen: _isOpen,
      );
      final answerKey = _questions.map((question) => question.correct!).toList();
      if (_editing) {
        await widget.repository.updateTask(widget.room.code, task, answerKey);
        ActivityLogService.instance.recordAudit(
          action: 'task_update',
          actor: 'instructor',
          target: widget.room.code,
          details: 'Updated task "${task.title}"',
        );
      } else {
        await widget.repository.publishTask(widget.room.code, task, answerKey);
        ActivityLogService.instance.recordAudit(
          action: 'task_create',
          actor: 'instructor',
          target: widget.room.code,
          details: 'Published task "${task.title}"',
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error, stackTrace) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _classroomActionError(
            error,
            stackTrace,
            action: _editing ? 'update the task' : 'publish the task',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _ClassroomDialog(
    title: _editing ? 'Edit task' : 'New task',
    icon: PixelIconKind.wrench,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<ClassroomTaskKind>(
            initialValue: _kind,
            decoration: const InputDecoration(labelText: 'Task format'),
            items: [
              for (final kind in ClassroomTaskKind.values)
                DropdownMenuItem(value: kind, child: Text(kind.label)),
            ],
            onChanged: _busy
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() {
                      _kind = value;
                      if (value != ClassroomTaskKind.npcMission) {
                        _targetNpcId = null;
                      }
                    });
                  },
          ),
          if (_kind == ClassroomTaskKind.npcMission) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _targetNpcId,
              decoration: const InputDecoration(labelText: 'NPC to visit'),
              items: [
                for (final npc in FlameSpriteRegistry.cast.values.where(
                  (npc) => npc.id != 'player',
                ))
                  DropdownMenuItem(value: npc.id, child: Text(npc.displayName)),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _targetNpcId = value),
            ),
          ],
          const SizedBox(height: 8),
          TextFormField(
            initialValue: _title,
            enabled: !_busy,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Task title'),
            onChanged: (value) => _title = value,
          ),
          TextFormField(
            initialValue: _instructions,
            enabled: !_busy,
            maxLength: 600,
            maxLines: _kind == ClassroomTaskKind.ciscoLab ? 8 : 2,
            decoration: InputDecoration(
              labelText: switch (_kind) {
                ClassroomTaskKind.quiz => 'Instructions (optional)',
                ClassroomTaskKind.npcMission => 'Task directions',
                ClassroomTaskKind.ciscoLab => 'Cisco lab instructions',
              },
            ),
            onChanged: (value) => _instructions = value,
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text('Open for student submissions'),
            value: _isOpen,
            onChanged: _busy
                ? null
                : (value) => setState(() => _isOpen = value),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Deadline:'),
              for (final preset in <(String, Duration?)>[
                ('None', null),
                ('24h', Duration(hours: 24)),
                ('3d', Duration(days: 3)),
                ('7d', Duration(days: 7)),
              ])
                ChoiceChip(
                  label: Text(preset.$1),
                  selected: preset.$2 == null ? _dueAtMs == null : false,
                  onSelected: _busy
                      ? null
                      : (_) => setState(() {
                          _dueAtMs = preset.$2 == null
                              ? null
                              : DateTime.now()
                                    .add(preset.$2!)
                                    .millisecondsSinceEpoch;
                        }),
                ),
              if (_dueAtMs != null)
                Text(
                  'Due ${DateTime.fromMillisecondsSinceEpoch(_dueAtMs!).toLocal().toString().substring(0, 16)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: HudPalette.amber,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _questions.length; i++)
            _questionFields(i, _questions[i]),
          if (_error != null) _ErrorText(_error!),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              children: [
                _buttonFeedback(
                  OutlinedButton(
                    onPressed: _busy || _questions.length >= 5
                        ? null
                        : () =>
                              setState(() => _questions.add(_QuestionDraft())),
                    child: const Text('Add question'),
                  ),
                  enabled: !_busy && _questions.length < 5,
                ),
                _buttonFeedback(
                  FilledButton(
                    onPressed: _busy ? null : _publish,
                    child: Text(
                      _busy
                          ? (_editing ? 'Saving…' : 'Publishing…')
                          : (_editing ? 'Save changes' : 'Publish task'),
                    ),
                  ),
                  enabled: !_busy,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _questionFields(int index, _QuestionDraft question) => Padding(
    key: ObjectKey(question),
    padding: const EdgeInsets.only(bottom: 8),
    child: PixelHudPanel(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: question.prompt,
                  enabled: !_busy,
                  maxLength: 240,
                  decoration: InputDecoration(
                    labelText:
                        '${_kind == ClassroomTaskKind.ciscoLab ? 'Checkpoint' : 'Question'} ${index + 1}',
                  ),
                  onChanged: (value) => question.prompt = value,
                ),
              ),
              if (_questions.length > 1)
                _buttonFeedback(
                  IconButton(
                    tooltip: 'Remove question ${index + 1}',
                    onPressed: _busy
                        ? null
                        : () => setState(() => _questions.remove(question)),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  enabled: !_busy,
                ),
            ],
          ),
          for (var option = 0; option < 4; option++)
            TextFormField(
              initialValue: question.options[option],
              enabled: !_busy,
              maxLength: 120,
              decoration: InputDecoration(labelText: 'Option ${option + 1}'),
              onChanged: (value) => question.options[option] = value,
            ),
          DropdownButton<int>(
            value: question.correct,
            hint: const Text('Select correct option'),
            onChanged: _busy
                ? null
                : (value) => setState(() => question.correct = value),
            items: [
              for (var option = 0; option < 4; option++)
                DropdownMenuItem(
                  value: option,
                  child: Text('Option ${option + 1}'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _PlayerTaskDialog extends StatefulWidget {
  const _PlayerTaskDialog({
    required this.repository,
    required this.room,
    required this.task,
    this.npcEncounter = false,
  });

  final ClassroomRepository repository;
  final Classroom room;
  final ClassroomTask task;
  final bool npcEncounter;

  @override
  State<_PlayerTaskDialog> createState() => _PlayerTaskDialogState();
}

class _PlayerTaskDialogState extends State<_PlayerTaskDialog> {
  late Future<TaskAttempt?> _attempt = _load();
  late final _answers = List<int?>.filled(widget.task.questions.length, null);
  bool _attachTopology = true;
  bool _busy = false;
  String? _error;

  Future<TaskAttempt?> _load() =>
      widget.repository.attempt(widget.room.code, widget.task.id);

  void _refresh() => setState(() {
    _attempt = _load();
  });

  Future<void> _save({required bool submit}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (submit) {
        final topo = widget.task.kind == ClassroomTaskKind.ciscoLab &&
                _attachTopology
            ? NetTraceAppState.instance.sandboxTopologyJson
            : null;
        await widget.repository.submitTask(
          widget.room.code,
          widget.task.id,
          _answers.cast<int>(),
          topologySnapshot: topo,
        );
      } else {
        await widget.repository.acceptTask(widget.room.code, widget.task.id);
      }
      if (mounted) _refresh();
    } catch (error, stackTrace) {
      if (mounted) {
        setState(
          () => _error = _classroomActionError(
            error,
            stackTrace,
            action: submit ? 'submit your answers' : 'accept the task',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _ClassroomDialog(
    title: widget.task.title,
    child: FutureBuilder(
      future: _attempt,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _Loading();
        }
        if (snapshot.hasError) {
          return _LoadError(onRetry: _refresh);
        }
        final attempt = snapshot.data;
        final submitted = attempt?.answers != null;
        final npcMission = widget.task.kind == ClassroomTaskKind.npcMission;
        final npcName = npcMission
            ? FlameSpriteRegistry.infoFor(widget.task.targetNpcId ?? 'unknown')
                  .displayName
            : null;
        final answered = _answers.whereType<int>().length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  PixelHudPanel(
                    fillColor: HudPalette.bgSlot,
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        PixelHudIcon(
                          kind: submitted
                              ? PixelIconKind.check
                              : PixelIconKind.notebook,
                          color: submitted
                              ? HudPalette.green
                              : HudPalette.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            submitted
                                ? 'Task complete'
                                : attempt == null
                                ? '${_answers.length} ${_answers.length == 1 ? 'question' : 'questions'}'
                                : npcMission && !widget.npcEncounter
                                ? 'NPC visit required'
                                : '$answered / ${_answers.length} answered',
                            style: _pixelTitle.copyWith(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (widget.task.instructions.isNotEmpty)
                    _taskInstructions(widget.task),
                  if (attempt?.answers != null) ...[
                    const Text('Submitted. Your instructor can see your score.'),
                    if (attempt!.isGraded ||
                        (attempt.instructorFeedback ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      PixelHudPanel(
                        fillColor: HudPalette.bgSlot,
                        accentColor: HudPalette.green,
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (attempt.isGraded)
                              Text(
                                'Instructor grade: ${attempt.instructorScore} / ${widget.task.questions.length}',
                                style: _pixelTitle.copyWith(
                                  fontSize: 12,
                                  color: HudPalette.green,
                                ),
                              ),
                            if ((attempt.instructorFeedback ?? '').isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Feedback: ${attempt.instructorFeedback}',
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ] else if (!widget.task.canAcceptSubmissions)
                    PixelHudPanel(
                      fillColor: HudPalette.bgSlot,
                      accentColor: NetTraceColors.danger,
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        !widget.task.isOpen
                            ? 'Submissions are closed for this task.'
                            : 'The submission deadline has passed.',
                      ),
                    )
                  else if (npcMission && widget.npcEncounter && attempt == null)
                    Text('Accept this task from the campus bulletin first.')
                  else if (attempt == null)
                    _buttonFeedback(
                      FilledButton(
                        onPressed: _busy ? null : () => _save(submit: false),
                        child: Text(_busy ? 'Accepting…' : 'Accept task'),
                      ),
                      enabled: !_busy,
                    )
                  else if (npcMission && !widget.npcEncounter)
                    PixelHudPanel(
                      fillColor: HudPalette.bgSlot,
                      padding: const EdgeInsets.all(10),
                      child: Text('Go talk to $npcName to answer this task.'),
                    )
                  else ...[
                    const Text(
                      'Choose one answer per question. You get one submission.',
                    ),
                    if (widget.task.kind == ClassroomTaskKind.ciscoLab) ...[
                      const SizedBox(height: 6),
                      Builder(
                        builder: (_) {
                          final topo =
                              NetTraceAppState.instance.sandboxTopologyJson;
                          final devices =
                              (topo?['devices'] as List?)?.length ?? 0;
                          final links = (topo?['links'] as List?)?.length ?? 0;
                          if (topo == null || devices == 0) {
                            return const Text(
                              'Tip: Build a topology in Network Sandbox to attach lab proof with your submission.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: HudPalette.amber,
                              ),
                            );
                          }
                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Attach Sandbox topology proof ($devices devices, $links links)',
                            ),
                            value: _attachTopology,
                            onChanged: _busy
                                ? null
                                : (v) => setState(
                                    () => _attachTopology = v ?? false,
                                  ),
                          );
                        },
                      ),
                    ],
                    for (var i = 0; i < _answers.length; i++) _question(i),
                  ],
                  if (_error != null) _ErrorText(_error!),
                ],
              ),
            ),
            if (attempt != null &&
                !submitted &&
                widget.task.canAcceptSubmissions &&
                (!npcMission || widget.npcEncounter))
              _buttonFeedback(
                FilledButton(
                  onPressed: _busy || _answers.contains(null)
                      ? null
                      : () => _save(submit: true),
                  child: Text(_busy ? 'Submitting…' : 'Submit answers'),
                ),
                enabled: !_busy && !_answers.contains(null),
              ),
          ],
        );
      },
    ),
  );

  Widget _taskInstructions(ClassroomTask task) {
    if (task.kind == ClassroomTaskKind.ciscoLab) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: PixelHudPanel(
          fillColor: const Color(0xFF07111D),
          padding: const EdgeInsets.all(10),
          child: Text(
            task.instructions,
            style: const TextStyle(
              fontFamily: 'monospace',
              color: Color(0xFF86EFAC),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(task.instructions),
    );
  }

  Widget _question(int index) {
    final question = widget.task.questions[index];
    final ciscoLab = widget.task.kind == ClassroomTaskKind.ciscoLab;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: PixelHudPanel(
        fillColor: ciscoLab ? const Color(0xFF07111D) : HudPalette.bgDark,
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ciscoLab)
              Text(
                'R1# CHECKPOINT ${index + 1}',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  color: Color(0xFF86EFAC),
                ),
              ),
            Text(
              ciscoLab ? question.prompt : '${index + 1}. ${question.prompt}',
              style: ciscoLab
                  ? Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontFamily: 'monospace',
                      color: const Color(0xFF86EFAC),
                    )
                  : Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            RadioGroup<int>(
              groupValue: _answers[index],
              onChanged: (value) => setState(() => _answers[index] = value),
              child: Column(
                children: [
                  for (
                    var option = 0;
                    option < question.options.length;
                    option++
                  )
                    RadioListTile<int>(
                      contentPadding: EdgeInsets.zero,
                      enabled: !_busy,
                      title: Text(question.options[option]),
                      value: option,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreDialog extends StatefulWidget {
  const _ScoreDialog({
    required this.repository,
    required this.room,
    required this.task,
  });

  final ClassroomRepository repository;
  final Classroom room;
  final ClassroomTask task;

  @override
  State<_ScoreDialog> createState() => _ScoreDialogState();
}

class _ScoreDialogState extends State<_ScoreDialog> {
  late Future<TaskResults> _results = _load();

  Future<TaskResults> _load() =>
      widget.repository.results(widget.room.code, widget.task.id);
  void _refresh() => setState(() {
    _results = _load();
  });

  Future<void> _openGradeDialog(
    TaskAttempt player,
    List<int> answerKey,
  ) async {
    final initialScore = player.scoreAgainst(answerKey) ?? 0;
    final scoreCtrl = TextEditingController(text: initialScore.toString());
    final feedbackCtrl = TextEditingController(
      text: player.instructorFeedback ?? '',
    );
    final saved = await showGameDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HudPalette.bgSlot,
        title: Text(
          'Grade ${player.nickname}',
          style: _pixelTitle.copyWith(fontSize: 14),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: scoreCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Score (0 - ${answerKey.length})',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: feedbackCtrl,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Instructor feedback (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save grade'),
          ),
        ],
      ),
    );
    final parsedScore = int.tryParse(scoreCtrl.text.trim());
    final feedbackText = feedbackCtrl.text.trim();
    scoreCtrl.dispose();
    feedbackCtrl.dispose();
    if (saved != true || parsedScore == null || !mounted) return;
    try {
      await widget.repository.gradeAttempt(
        widget.room.code,
        widget.task.id,
        player.playerId,
        score: parsedScore.clamp(0, answerKey.length),
        feedback: feedbackText,
      );
      _refresh();
    } catch (error, stackTrace) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _classroomActionError(
              error,
              stackTrace,
              action: 'save the grade',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => _ClassroomDialog(
    title: '${widget.task.title} scores',
    icon: PixelIconKind.monitor,
    child: FutureBuilder(
      future: _results,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _Loading();
        }
        if (snapshot.hasError) return _LoadError(onRetry: _refresh);
        final results = snapshot.data!;
        return ListView(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: _buttonFeedback(
                TextButton(
                  onPressed: _refresh,
                  child: const Text('Refresh scores'),
                ),
                enabled: true,
              ),
            ),
            if (results.attempts.isEmpty)
              const Text('No players have accepted this task.'),
            for (final player in results.attempts)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: PixelHudPanel(
                  fillColor: HudPalette.bgSlot,
                  accentColor: player.answers == null
                      ? HudPalette.amber
                      : HudPalette.green,
                  child: ListTile(
                    leading: PixelHudIcon(
                      kind: player.answers == null
                          ? PixelIconKind.notebook
                          : PixelIconKind.check,
                      color: player.answers == null
                          ? HudPalette.amber
                          : HudPalette.green,
                      size: 20,
                    ),
                    title: Text(player.nickname),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Player ${player.playerId.length <= 6 ? player.playerId : player.playerId.substring(0, 6)}',
                        ),
                        if (player.topologySnapshot != null)
                          Text(
                            'Lab proof: ${(player.topologySnapshot!['devices'] as List?)?.length ?? 0} devices, ${(player.topologySnapshot!['links'] as List?)?.length ?? 0} links',
                            style: const TextStyle(
                              fontSize: 11,
                              color: HudPalette.cyan,
                            ),
                          ),
                        if ((player.instructorFeedback ?? '').isNotEmpty)
                          Text(
                            'Feedback: ${player.instructorFeedback}',
                            style: const TextStyle(fontSize: 11),
                          ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(switch (player.scoreAgainst(
                          results.answerKey,
                        )) {
                          final int score =>
                            '$score / ${results.answerKey.length}',
                          null => 'Accepted',
                        }, style: _pixelTitle.copyWith(fontSize: 14)),
                        if (player.answers != null) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () =>
                                _openGradeDialog(player, results.answerKey),
                            child: const Text('Grade'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Could not load classroom data.'),
        _buttonFeedback(
          TextButton(onPressed: onRetry, child: const Text('Try again')),
          enabled: true,
        ),
      ],
    ),
  );
}

class _InstructorReportDialog extends StatefulWidget {
  const _InstructorReportDialog({
    required this.repository,
    required this.room,
    required this.tasks,
  });

  final ClassroomRepository repository;
  final Classroom room;
  final List<ClassroomTask> tasks;

  @override
  State<_InstructorReportDialog> createState() =>
      _InstructorReportDialogState();
}

class _InstructorReportDialogState extends State<_InstructorReportDialog> {
  late Future<List<TaskResults>> _reportFuture = _load();

  Future<List<TaskResults>> _load() => Future.wait(
    widget.tasks.map(
      (task) => widget.repository.results(widget.room.code, task.id),
    ),
  );

  void _refresh() => setState(() {
    _reportFuture = _load();
  });

  String _buildCsv(List<TaskResults> allResults) {
    final buffer = StringBuffer('Task,Format,Questions,Accepted,Submitted,AvgScore\n');
    for (var i = 0; i < widget.tasks.length; i++) {
      final task = widget.tasks[i];
      final res = allResults[i];
      final submitted = res.attempts.where((a) => a.answers != null).toList();
      final totalCorrect = submitted.fold<int>(
        0,
        (sum, attempt) => sum + (attempt.scoreAgainst(res.answerKey) ?? 0),
      );
      final maxPossible = submitted.length * res.answerKey.length;
      final avgPct = maxPossible == 0
          ? '0%'
          : '${((totalCorrect / maxPossible) * 100).round()}%';
      final safeTitle = task.title.replaceAll('"', '""');
      buffer.writeln(
        '"$safeTitle",${task.kind.name},${task.questions.length},${res.attempts.length},${submitted.length},$avgPct',
      );
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) => _ClassroomDialog(
    title: 'Classroom Report',
    icon: PixelIconKind.monitor,
    child: widget.tasks.isEmpty
        ? const Center(child: Text('No tasks posted yet.'))
        : FutureBuilder<List<TaskResults>>(
            future: _reportFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const _Loading();
              }
              if (snapshot.hasError) return _LoadError(onRetry: _refresh);
              final allResults = snapshot.data!;
              var totalAttempts = 0;
              var totalSubmissions = 0;
              var totalEarned = 0;
              var totalMax = 0;
              for (final res in allResults) {
                totalAttempts += res.attempts.length;
                for (final attempt in res.attempts) {
                  final score = attempt.scoreAgainst(res.answerKey);
                  if (score != null) {
                    totalSubmissions += 1;
                    totalEarned += score;
                    totalMax += res.answerKey.length;
                  }
                }
              }
              final overallAvg = totalMax == 0
                  ? '0%'
                  : '${((totalEarned / totalMax) * 100).round()}%';

              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SUMMARY · ${widget.room.name}',
                        style: _pixelTitle.copyWith(
                          fontSize: 12,
                          color: HudPalette.cyan,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: _buildCsv(allResults)),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('CSV report copied.'),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.copy, size: 15),
                            label: const Text('Copy CSV'),
                          ),
                          TextButton(
                            onPressed: _refresh,
                            child: const Text('Refresh'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(9)),
                      color: const Color(0xFF111C30),
                      border: Border.all(
                        color: const Color(0xFF2B3B56),
                        width: 1.5,
                      ),
                    ),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        Text('Tasks: ${widget.tasks.length}'),
                        Text('Accepted: $totalAttempts'),
                        Text('Submitted: $totalSubmissions'),
                        Text(
                          'Avg Score: $overallAvg',
                          style: const TextStyle(
                            color: HudPalette.green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < widget.tasks.length; i++) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(9)),
                        color: const Color(0xFF111C30),
                        border: Border.all(color: const Color(0xFF2B3B56)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.tasks[i].title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Accepted: ${allResults[i].attempts.length} · Submitted: ${allResults[i].attempts.where((a) => a.answers != null).length}',
                                  style: const TextStyle(
                                    color: HudPalette.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            () {
                              final subs = allResults[i].attempts
                                  .where((a) => a.answers != null)
                                  .toList();
                              final earned = subs.fold<int>(
                                0,
                                (s, a) =>
                                    s +
                                    (a.scoreAgainst(allResults[i].answerKey) ??
                                        0),
                              );
                              final maxPts =
                                  subs.length * allResults[i].answerKey.length;
                              return maxPts == 0
                                  ? '0%'
                                  : '${((earned / maxPts) * 100).round()}%';
                            }(),
                            style: _pixelTitle.copyWith(
                              fontSize: 13,
                              color: HudPalette.amber,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
  );
}

class _AuditLogDialog extends StatefulWidget {
  const _AuditLogDialog({required this.repository, required this.room});

  final ClassroomRepository repository;
  final Classroom room;

  @override
  State<_AuditLogDialog> createState() => _AuditLogDialogState();
}

class _AuditLogDialogState extends State<_AuditLogDialog> {
  late final Future<List<AuditLogEntry>> _cloudLogs = _load();

  Future<List<AuditLogEntry>> _load() async {
    try {
      return await widget.repository.auditLogs(widget.room.code);
    } catch (_) {
      return const <AuditLogEntry>[];
    }
  }

  String _formatTime(int timestampMs) {
    if (timestampMs <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final service = ActivityLogService.instance;
    return _ClassroomDialog(
      title: 'Activity Log',
      icon: PixelIconKind.notebook,
      child: FutureBuilder<List<AuditLogEntry>>(
        future: _cloudLogs,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _Loading();
          }
          final cloud = snapshot.data ?? const <AuditLogEntry>[];
          return ListenableBuilder(
            listenable: service,
            builder: (context, _) {
              final logs = cloud.isNotEmpty ? cloud : service.auditLogs;
              if (logs.isEmpty) {
                return const Center(child: Text('No activity recorded yet.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: logs.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: Color(0xFF1E2C44)),
                itemBuilder: (context, index) {
                  final entry = logs[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          color: const Color(0xFF16283A),
                          child: Text(
                            entry.action.toUpperCase(),
                            style: const TextStyle(
                              fontFamily: 'Silkscreen',
                              color: HudPalette.cyan,
                              fontSize: 8.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            entry.details,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(entry.timestampMs),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            color: HudPalette.textMuted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

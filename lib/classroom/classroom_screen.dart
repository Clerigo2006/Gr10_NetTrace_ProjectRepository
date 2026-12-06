import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/classroom/classroom_repository.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/game_transitions.dart';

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
  builder: (_) => _ClassroomDialog(
    title: 'Campus Bulletin',
    bulletin: true,
    child: _ClassroomBoard(repository: repository, instructor: false),
  ),
);

class InstructorScreen extends StatelessWidget {
  const InstructorScreen({
    super.key,
    this.repository = const FirestoreClassroomRepository(),
  });

  final ClassroomRepository repository;

  @override
  Widget build(BuildContext context) => _ClassroomTheme(
    child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(_labArt, fit: BoxFit.cover, excludeFromSemantics: true),
          const ColoredBox(color: Color(0xA3091421)),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: GameEntrance(
                    child: Column(
                      children: [
                        _PanelHeading(
                          title: 'Instructor Mode',
                          icon: PixelIconKind.monitor,
                          action: Navigator.canPop(context)
                              ? const BackButton()
                              : const SizedBox(height: 48),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: PixelHudPanel(
                            fillColor: const Color(0xF0101B2A),
                            padding: const EdgeInsets.all(10),
                            child: _ClassroomBoard(
                              repository: repository,
                              instructor: true,
                            ),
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
    child: Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 490),
        child: PixelHudPanel(
          fillColor: bulletin
              ? const Color(0xFF503622)
              : const Color(0xFF101A2C),
          borderColor: bulletin
              ? const Color(0xFFCA9960)
              : HudPalette.borderSlate,
          padding: const EdgeInsets.all(6),
          child: Column(
            children: [
              _PanelHeading(
                title: title,
                icon: icon,
                action: _buttonFeedback(
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                  enabled: true,
                ),
              ),
              Expanded(
                child: CustomPaint(
                  painter: bulletin ? const _CorkPainter() : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                    child: SizedBox.expand(child: child),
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

class _ClassroomBoard extends StatefulWidget {
  const _ClassroomBoard({required this.repository, required this.instructor});

  final ClassroomRepository repository;
  final bool instructor;

  @override
  State<_ClassroomBoard> createState() => _ClassroomBoardState();
}

class _ClassroomBoardState extends State<_ClassroomBoard> {
  ClassroomRepository get _repository => widget.repository;
  Future<({Classroom? room, List<ClassroomTask> tasks})>? _board;

  @override
  void initState() {
    super.initState();
    if (_repository.signedIn) _board = _load();
  }

  Future<({Classroom? room, List<ClassroomTask> tasks})> _load() async {
    final room = await _repository.activeClassroom(
      instructor: widget.instructor,
    );
    return (
      room: room,
      tasks: room == null
          ? <ClassroomTask>[]
          : await _repository.tasks(room.code),
    );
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

  Future<void> _publish(Classroom room) async {
    final published = await showGameDialog<bool>(
      context: context,
      builder: (_) => _TaskEditor(repository: _repository, room: room),
    );
    if (published == true && mounted) _refresh();
  }

  Future<void> _manageMembers(Classroom room) => showGameDialog<void>(
    context: context,
    builder: (_) => _ClassroomDialog(
      title: 'STUDENT ACCESS',
      child: _MemberList(repository: _repository, room: room),
    ),
  );

  Future<void> _leaveClassroom(Classroom room) async {
    final confirmed = await showGameDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave classroom?'),
        content: Text(
          'You will lose access to ${room.name} tasks until you join again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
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
        return ListView(
          children: [
            _RoomBanner(
              instructor: widget.instructor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(room.name, style: _pixelTitle.copyWith(fontSize: 16)),
                  if (widget.instructor) ...[
                    const SizedBox(height: 4),
                    SelectableText(
                      'Class code  ${room.code}',
                      style: const TextStyle(color: HudPalette.blue),
                    ),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (widget.instructor) ...[
                        _buttonFeedback(
                          FilledButton(
                            onPressed: () => _publish(room),
                            child: const Text('New task'),
                          ),
                          enabled: true,
                        ),
                        _buttonFeedback(
                          OutlinedButton(
                            onPressed: () => _manageMembers(room),
                            child: const Text('Manage access'),
                          ),
                          enabled: true,
                        ),
                        _buttonFeedback(
                          OutlinedButton(
                            onPressed: () async {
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
                            child: const Text('Copy code'),
                          ),
                          enabled: true,
                        ),
                      ] else
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _buttonFeedback(
                              OutlinedButton(
                                onPressed: _chooseClassroom,
                                child: const Text('Switch classroom'),
                              ),
                              enabled: true,
                            ),
                            _buttonFeedback(
                              OutlinedButton(
                                onPressed: () => _leaveClassroom(room),
                                child: const Text('Leave classroom'),
                              ),
                              enabled: true,
                            ),
                          ],
                        ),
                      _buttonFeedback(
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Refresh'),
                        ),
                        enabled: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixelHudPanel(
              fillColor: const Color(0xFF162537),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Text(
                'Posted tasks · ${tasks.length}',
                style: _pixelTitle.copyWith(fontSize: 12),
              ),
            ),
            const SizedBox(height: 8),
            if (tasks.isEmpty)
              const PixelHudPanel(
                fillColor: HudPalette.bgSlotMuted,
                padding: EdgeInsets.all(14),
                child: Text('No tasks posted.'),
              ),
            for (final task in tasks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _TaskNotice(
                  task: task,
                  instructor: widget.instructor,
                  onOpen: () => showGameDialog<void>(
                    context: context,
                    builder: (_) => widget.instructor
                        ? _ScoreDialog(
                            repository: _repository,
                            room: room,
                            task: task,
                          )
                        : _PlayerTaskDialog(
                            repository: _repository,
                            room: room,
                            task: task,
                          ),
                  ),
                ),
              ),
          ],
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

  @override
  void initState() {
    super.initState();
    _members = widget.repository.members(widget.room.code);
  }

  Future<void> _remove(ClassroomMember member) async {
    final confirmed = await showGameDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove student access?'),
        content: Text('${member.nickname} will lose access to this classroom.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.repository.removeMember(widget.room.code, member.uid);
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFFFCA5A5)),
              ),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: members.length,
              itemBuilder: (context, index) {
                final member = members[index];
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
  String prompt = '';
  final options = List.filled(4, '');
  int? correct;

  bool get complete =>
      prompt.trim().isNotEmpty &&
      options.every((option) => option.trim().isNotEmpty) &&
      options.map((option) => option.trim().toLowerCase()).toSet().length ==
          4 &&
      correct != null;
}

class _TaskEditor extends StatefulWidget {
  const _TaskEditor({required this.repository, required this.room});

  final ClassroomRepository repository;
  final Classroom room;

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  String _title = '';
  String _instructions = '';
  final _questions = [_QuestionDraft()];
  String? _error;
  bool _busy = false;

  Future<void> _publish() async {
    if (_busy) return;
    if (_title.trim().isEmpty ||
        !_questions.every((question) => question.complete)) {
      setState(
        () => _error = 'Enter a title, four distinct options for each question, and an answer key.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.publishTask(
        widget.room.code,
        ClassroomTask('', _title.trim(), _instructions.trim(), [
          for (final question in _questions)
            TaskQuestion(
              question.prompt.trim(),
              question.options.map((option) => option.trim()).toList(),
            ),
        ]),
        _questions.map((question) => question.correct!).toList(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error, stackTrace) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _classroomActionError(
            error,
            stackTrace,
            action: 'publish the task',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _ClassroomDialog(
    title: 'New task',
    icon: PixelIconKind.wrench,
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            enabled: !_busy,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Task title'),
            onChanged: (value) => _title = value,
          ),
          TextField(
            enabled: !_busy,
            maxLength: 600,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Instructions (optional)',
            ),
            onChanged: (value) => _instructions = value,
          ),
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
                    child: Text(_busy ? 'Publishing…' : 'Publish task'),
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
                child: TextField(
                  enabled: !_busy,
                  maxLength: 240,
                  decoration: InputDecoration(
                    labelText: 'Question ${index + 1}',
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
            TextField(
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
  });

  final ClassroomRepository repository;
  final Classroom room;
  final ClassroomTask task;

  @override
  State<_PlayerTaskDialog> createState() => _PlayerTaskDialogState();
}

class _PlayerTaskDialogState extends State<_PlayerTaskDialog> {
  late Future<TaskAttempt?> _attempt = _load();
  late final _answers = List<int?>.filled(widget.task.questions.length, null);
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
        await widget.repository.submitTask(
          widget.room.code,
          widget.task.id,
          _answers.cast<int>(),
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
                                : '$answered / ${_answers.length} answered',
                            style: _pixelTitle.copyWith(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (widget.task.instructions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(widget.task.instructions),
                    ),
                  if (attempt?.answers != null)
                    const Text('Submitted. Your instructor can see your score.')
                  else if (attempt == null)
                    _buttonFeedback(
                      FilledButton(
                        onPressed: _busy ? null : () => _save(submit: false),
                        child: Text(_busy ? 'Accepting…' : 'Accept task'),
                      ),
                      enabled: !_busy,
                    )
                  else ...[
                    const Text(
                      'Choose one answer per question. You get one submission.',
                    ),
                    for (var i = 0; i < _answers.length; i++) _question(i),
                  ],
                  if (_error != null) _ErrorText(_error!),
                ],
              ),
            ),
            if (attempt != null && !submitted)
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

  Widget _question(int index) {
    final question = widget.task.questions[index];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: PixelHudPanel(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${index + 1}. ${question.prompt}',
              style: Theme.of(context).textTheme.titleSmall,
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
                    subtitle: Text(
                      'Player ${player.playerId.length <= 6 ? player.playerId : player.playerId.substring(0, 6)}',
                    ),
                    trailing: Text(switch (player.scoreAgainst(
                      results.answerKey,
                    )) {
                      final int score => '$score / ${results.answerKey.length}',
                      null => 'Accepted',
                    }, style: _pixelTitle.copyWith(fontSize: 14)),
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

import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:nettrace_development/services/activity_log_service.dart';
import 'package:nettrace_development/state/app_state.dart';

class Classroom {
  const Classroom(this.code, this.name);

  final String code;
  final String name;
}

class ClassroomMember {
  const ClassroomMember({required this.uid, required this.nickname});

  final String uid;
  final String nickname;
}

class TaskQuestion {
  const TaskQuestion(this.prompt, this.options);

  final String prompt;
  final List<String> options;

  Map<String, Object> toJson() => {'prompt': prompt, 'options': options};

  factory TaskQuestion.fromJson(Map<String, dynamic> data) => TaskQuestion(
    data['prompt'] as String,
    List<String>.from(data['options'] as List),
  );
}

enum ClassroomTaskKind {
  quiz,
  npcMission,
  ciscoLab;

  String get label => switch (this) {
    quiz => 'Multiple-choice quiz',
    npcMission => 'Talk to an NPC',
    ciscoLab => 'Cisco-style lab',
  };

  static ClassroomTaskKind fromValue(Object? value) => switch (value) {
    null || 'quiz' => quiz,
    'npcMission' => npcMission,
    'ciscoLab' => ciscoLab,
    _ => throw FormatException('Unknown classroom task kind: $value'),
  };
}

class ClassroomTask {
  const ClassroomTask(
    this.id,
    this.title,
    this.instructions,
    this.questions, {
    this.kind = ClassroomTaskKind.quiz,
    this.targetNpcId,
    this.dueAtMs,
    this.isOpen = true,
  });

  final String id;
  final String title;
  final String instructions;
  final List<TaskQuestion> questions;
  final ClassroomTaskKind kind;
  final String? targetNpcId;
  final int? dueAtMs;
  final bool isOpen;

  bool get isPastDue =>
      dueAtMs != null && DateTime.now().millisecondsSinceEpoch > dueAtMs!;
  bool get canAcceptSubmissions => isOpen && !isPastDue;

  factory ClassroomTask.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return ClassroomTask(
      doc.id,
      data['title'] as String,
      data['instructions'] as String,
      (data['questions'] as List)
          .map(
            (question) => TaskQuestion.fromJson(
              Map<String, dynamic>.from(question as Map),
            ),
          )
          .toList(growable: false),
      kind: ClassroomTaskKind.fromValue(data['kind']),
      targetNpcId: data['targetNpcId'] as String?,
      dueAtMs: (data['dueAtMs'] as num?)?.toInt(),
      isOpen: data['isOpen'] as bool? ?? true,
    );
  }
}

class TaskAttempt {
  const TaskAttempt(
    this.playerId,
    this.nickname,
    this.answers, {
    this.instructorScore,
    this.instructorFeedback,
    this.gradedAtMs,
    this.topologySnapshot,
  });

  final String playerId;
  final String nickname;
  final List<int>? answers;
  final int? instructorScore;
  final String? instructorFeedback;
  final int? gradedAtMs;
  final Map<String, dynamic>? topologySnapshot;

  bool get isGraded => instructorScore != null;

  factory TaskAttempt.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final answers = data['answers'] as List?;
    final rawGraded = data['gradedAt'];
    int? gradedMs;
    if (rawGraded is Timestamp) {
      gradedMs = rawGraded.millisecondsSinceEpoch;
    } else if (rawGraded is num) {
      gradedMs = rawGraded.toInt();
    }
    final rawTopology = data['topologySnapshot'];
    return TaskAttempt(
      doc.id,
      data['nickname'] as String,
      answers == null ? null : List<int>.from(answers),
      instructorScore: (data['instructorScore'] as num?)?.toInt(),
      instructorFeedback: (data['instructorFeedback'] as String?)?.trim(),
      gradedAtMs: gradedMs,
      topologySnapshot: rawTopology is Map
          ? Map<String, dynamic>.from(rawTopology)
          : null,
    );
  }

  int? scoreAgainst(List<int> answerKey) {
    if (instructorScore != null) return instructorScore;
    final submitted = answers;
    if (submitted == null || submitted.length != answerKey.length) return null;
    var correct = 0;
    for (var i = 0; i < answerKey.length; i++) {
      if (submitted[i] == answerKey[i]) correct++;
    }
    return correct;
  }
}

class TaskResults {
  const TaskResults(this.answerKey, this.attempts);

  final List<int> answerKey;
  final List<TaskAttempt> attempts;
}

class ClassroomAnnouncement {
  const ClassroomAnnouncement({
    required this.id,
    required this.title,
    required this.message,
    required this.authorUid,
    required this.createdAtMs,
  });

  final String id;
  final String title;
  final String message;
  final String authorUid;
  final int createdAtMs;

  factory ClassroomAnnouncement.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    int ts = 0;
    final rawTs = data['createdAtMs'];
    if (rawTs is num) {
      ts = rawTs.toInt();
    } else if (data['createdAt'] is Timestamp) {
      ts = (data['createdAt'] as Timestamp).millisecondsSinceEpoch;
    }
    return ClassroomAnnouncement(
      id: doc.id,
      title: (data['title'] as String? ?? '').trim(),
      message: (data['message'] as String? ?? '').trim(),
      authorUid: (data['authorUid'] as String? ?? '').trim(),
      createdAtMs: ts,
    );
  }
}

abstract class ClassroomRepository {
  bool get signedIn;
  Future<Classroom?> activeClassroom({required bool instructor});
  Future<Classroom> createClassroom(String name);
  Future<Classroom> joinClassroom(String code);
  Future<List<ClassroomMember>> members(String code);
  Future<void> removeMember(String code, String uid);
  Future<void> leaveClassroom(String code);
  Future<List<ClassroomTask>> tasks(String code);
  Future<void> publishTask(
    String code,
    ClassroomTask task,
    List<int> answerKey,
  );
  Future<List<int>> taskAnswerKey(String code, String taskId);
  Future<void> updateTask(
    String code,
    ClassroomTask task,
    List<int> answerKey,
  );
  Future<void> deleteTask(String code, String taskId);
  Future<TaskAttempt?> attempt(String code, String taskId);
  Future<void> acceptTask(String code, String taskId);
  Future<void> submitTask(
    String code,
    String taskId,
    List<int> answers, {
    Map<String, dynamic>? topologySnapshot,
  });
  Future<void> gradeAttempt(
    String code,
    String taskId,
    String studentUid, {
    required int score,
    String? feedback,
  });
  Future<TaskResults> results(String code, String taskId);
  Future<List<AuditLogEntry>> auditLogs(String code);
  Future<List<ClassroomAnnouncement>> announcements(String code);
  Future<void> postAnnouncement(
    String code, {
    required String title,
    required String message,
  });
  Future<void> deleteAnnouncement(String code, String announcementId);
}

class FirestoreClassroomRepository implements ClassroomRepository {
  const FirestoreClassroomRepository();

  User? get _user => Firebase.apps.isEmpty || NetTraceAppState.instance.isGuest
      ? null
      : FirebaseAuth.instance.currentUser;

  @override
  bool get signedIn => _user != null;

  String get _uid =>
      _user?.uid ?? (throw StateError('Sign in to use classrooms.'));
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  static const _server = GetOptions(source: Source.server);

  DocumentReference<Map<String, dynamic>> _class(String code) =>
      _db.collection('classrooms').doc(code);

  DocumentReference<Map<String, dynamic>> _account(String uid, String type) =>
      _db
          .collection('classroomAccounts')
          .doc(uid)
          .collection('settings')
          .doc(type);

  DocumentReference<Map<String, dynamic>> _task(String code, String taskId) =>
      _class(code).collection('tasks').doc(taskId);

  @override
  Future<Classroom?> activeClassroom({required bool instructor}) async {
    final uid = _uid;
    final setting = _account(uid, instructor ? 'owned' : 'joined');
    final settings = await setting.get(_server);
    final code = settings.data()?['code'] as String?;
    if (code == null) return null;
    if (!instructor) {
      final membership = await _class(code).collection('members').doc(uid).get(
        _server,
      );
      if (!membership.exists) {
        await setting.delete();
        return null;
      }
    }
    return _readClassroom(code);
  }

  Future<Classroom> _readClassroom(String code) async {
    final doc = await _class(code).get(_server);
    return Classroom(code, doc.data()!['name'] as String);
  }

  @override
  Future<Classroom> createClassroom(String name) async {
    final uid = _uid;
    final random = Random.secure();
    final code = List.generate(
      12,
      (_) => random.nextInt(16).toRadixString(16),
    ).join().toUpperCase();
    final owned = _account(uid, 'owned');
    final createdCode = await _db.runTransaction((transaction) async {
      final existing = (await transaction.get(owned)).data();
      if (existing != null) return existing['code'] as String;
      transaction.set(_class(code), {'name': name, 'ownerId': uid});
      transaction.set(owned, {'code': code});
      return code;
    });
    return createdCode == code
        ? Classroom(code, name)
        : _readClassroom(createdCode);
  }

  @override
  Future<Classroom> joinClassroom(String code) async {
    final uid = _uid;
    final nickname = String.fromCharCodes(
      NetTraceAppState.instance.nickname.trim().runes.take(48),
    );
    await _db.runTransaction((transaction) async {
      transaction.set(_class(code).collection('members').doc(uid), {
        'joined': true,
        'nickname': nickname.isEmpty ? 'Student' : nickname,
      });
      transaction.set(_account(uid, 'joined'), {'code': code});
    });
    return _readClassroom(code);
  }

  @override
  Future<List<ClassroomMember>> members(String code) async {
    final snapshot = await _class(
      code,
    ).collection('members').limit(200).get(_server);
    return snapshot.docs
        .map(
          (doc) => ClassroomMember(
            uid: doc.id,
            nickname: doc.data()['nickname'] as String? ??
                'Student ${doc.id.substring(0, min(6, doc.id.length))}',
          ),
        )
        .toList(growable: false);
  }

  Future<void> _recordClassroomAudit(
    String code, {
    required String action,
    required String details,
  }) async {
    try {
      await _class(code).collection('auditLogs').add({
        'action': action,
        'actor': _uid,
        'target': code,
        'details': details.length > 300 ? details.substring(0, 300) : details,
        'timestampMs': DateTime.now().millisecondsSinceEpoch,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Non-fatal if audit rules or offline cache reject secondary log writes.
    }
  }

  @override
  Future<void> removeMember(String code, String uid) async {
    if (uid == _uid) {
      throw StateError('Use Leave classroom to remove your own access.');
    }
    await _class(code).collection('members').doc(uid).delete();
    await _recordClassroomAudit(
      code,
      action: 'member_remove',
      details: 'Removed student $uid from classroom',
    );
  }

  @override
  Future<void> leaveClassroom(String code) async {
    final uid = _uid;
    await _db.runTransaction((transaction) async {
      transaction.delete(_class(code).collection('members').doc(uid));
      transaction.delete(_account(uid, 'joined'));
    });
  }

  @override
  Future<List<ClassroomTask>> tasks(String code) async {
    final docs = await _class(code)
        .collection('tasks')
        .orderBy('publishedAt', descending: true)
        .limit(50)
        .get(_server);
    return docs.docs.map(ClassroomTask.fromDoc).toList(growable: false);
  }

  @override
  Future<void> publishTask(
    String code,
    ClassroomTask task,
    List<int> answerKey,
  ) async {
    final room = _class(code);
    final ref = room.collection('tasks').doc();
    await _db.runTransaction((transaction) async {
      transaction.set(ref, {
        'title': task.title,
        'instructions': task.instructions,
        'kind': task.kind.name,
        if (task.targetNpcId != null) 'targetNpcId': task.targetNpcId,
        'isOpen': task.isOpen,
        if (task.dueAtMs != null) 'dueAtMs': task.dueAtMs,
        'questions': task.questions
            .map((question) => question.toJson())
            .toList(),
        'publishedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(room.collection('answerKeys').doc(ref.id), {
        'answers': answerKey,
      });
    });
    await _recordClassroomAudit(
      code,
      action: 'task_create',
      details: 'Published task "${task.title}"',
    );
  }

  @override
  Future<List<int>> taskAnswerKey(String code, String taskId) async {
    final doc = await _class(
      code,
    ).collection('answerKeys').doc(taskId).get(_server);
    return List<int>.from(doc.data()?['answers'] as List? ?? const <int>[]);
  }

  @override
  Future<void> updateTask(
    String code,
    ClassroomTask task,
    List<int> answerKey,
  ) async {
    final room = _class(code);
    final ref = _task(code, task.id);
    await _db.runTransaction((transaction) async {
      transaction.update(ref, {
        'title': task.title,
        'instructions': task.instructions,
        'kind': task.kind.name,
        'targetNpcId': task.targetNpcId ?? FieldValue.delete(),
        'isOpen': task.isOpen,
        'dueAtMs': task.dueAtMs ?? FieldValue.delete(),
        'questions': task.questions
            .map((question) => question.toJson())
            .toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(room.collection('answerKeys').doc(task.id), {
        'answers': answerKey,
      });
    });
    await _recordClassroomAudit(
      code,
      action: 'task_update',
      details: 'Updated task "${task.title}"',
    );
  }

  @override
  Future<void> deleteTask(String code, String taskId) async {
    final room = _class(code);
    final taskRef = _task(code, taskId);
    final attempts = await taskRef.collection('attempts').get(_server);
    final batch = _db.batch();
    for (final attempt in attempts.docs) {
      batch.delete(attempt.reference);
    }
    batch.delete(room.collection('answerKeys').doc(taskId));
    batch.delete(taskRef);
    await batch.commit();
    await _recordClassroomAudit(
      code,
      action: 'task_delete',
      details: 'Deleted task $taskId',
    );
  }

  @override
  Future<TaskAttempt?> attempt(String code, String taskId) async {
    final doc = await _task(
      code,
      taskId,
    ).collection('attempts').doc(_uid).get(_server);
    return doc.exists ? TaskAttempt.fromDoc(doc) : null;
  }

  @override
  Future<void> acceptTask(String code, String taskId) async {
    final ref = _task(code, taskId).collection('attempts').doc(_uid);
    final nickname = String.fromCharCodes(
      NetTraceAppState.instance.nickname.trim().runes.take(48),
    );
    await _db.runTransaction((transaction) async {
      if ((await transaction.get(ref)).exists) return;
      transaction.set(ref, {
        'nickname': nickname,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> submitTask(
    String code,
    String taskId,
    List<int> answers, {
    Map<String, dynamic>? topologySnapshot,
  }) async {
    final taskDoc = await _task(code, taskId).get(_server);
    if (!taskDoc.exists) throw StateError('Task not found.');
    final task = ClassroomTask.fromDoc(taskDoc);
    if (!task.isOpen) {
      throw StateError('Submissions are closed for this task.');
    }
    if (task.isPastDue) {
      throw StateError('The deadline for this task has passed.');
    }
    final ref = _task(code, taskId).collection('attempts').doc(_uid);
    await _db.runTransaction((transaction) async {
      final existing = (await transaction.get(ref)).data();
      if (existing == null) {
        throw StateError('Accept the task before submitting.');
      }
      if (existing.containsKey('submittedAt')) return;
      transaction.update(ref, {
        'answers': answers,
        'topologySnapshot': ?topologySnapshot,
        'submittedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> gradeAttempt(
    String code,
    String taskId,
    String studentUid, {
    required int score,
    String? feedback,
  }) async {
    final ref = _task(code, taskId).collection('attempts').doc(studentUid);
    final trimmed = feedback?.trim() ?? '';
    await ref.update({
      'instructorScore': score,
      'instructorFeedback': trimmed.isEmpty ? FieldValue.delete() : trimmed,
      'gradedAt': FieldValue.serverTimestamp(),
    });
    await _recordClassroomAudit(
      code,
      action: 'task_grade',
      details: 'Graded student $studentUid on task $taskId (score: $score)',
    );
  }

  @override
  Future<TaskResults> results(String code, String taskId) async {
    final records = await (
      _class(code).collection('answerKeys').doc(taskId).get(_server),
      _task(
        code,
        taskId,
      ).collection('attempts').orderBy('acceptedAt').get(_server),
    ).wait;
    return TaskResults(
      List<int>.from(records.$1.data()!['answers'] as List),
      records.$2.docs.map(TaskAttempt.fromDoc).toList(growable: false),
    );
  }

  @override
  Future<List<AuditLogEntry>> auditLogs(String code) async {
    final docs = await _class(code)
        .collection('auditLogs')
        .orderBy('timestampMs', descending: true)
        .limit(50)
        .get(_server);
    return docs.docs
        .map(
          (doc) => AuditLogEntry.fromJson({
            'id': doc.id,
            ...doc.data(),
          }),
        )
        .toList(growable: false);
  }

  @override
  Future<List<ClassroomAnnouncement>> announcements(String code) async {
    final docs = await _class(code)
        .collection('announcements')
        .orderBy('createdAtMs', descending: true)
        .limit(30)
        .get(_server);
    return docs.docs
        .map(ClassroomAnnouncement.fromDoc)
        .toList(growable: false);
  }

  @override
  Future<void> postAnnouncement(
    String code, {
    required String title,
    required String message,
  }) async {
    final cleanTitle = title.trim();
    final cleanMsg = message.trim();
    await _class(code).collection('announcements').add({
      'title': cleanTitle,
      'message': cleanMsg,
      'authorUid': _uid,
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _recordClassroomAudit(
      code,
      action: 'announcement_create',
      details: 'Posted announcement "$cleanTitle"',
    );
  }

  @override
  Future<void> deleteAnnouncement(String code, String announcementId) async {
    await _class(code).collection('announcements').doc(announcementId).delete();
    await _recordClassroomAudit(
      code,
      action: 'announcement_delete',
      details: 'Deleted announcement $announcementId',
    );
  }
}

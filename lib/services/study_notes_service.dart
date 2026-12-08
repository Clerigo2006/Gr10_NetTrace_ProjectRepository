import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class RemoteStudyNote {
  const RemoteStudyNote({
    required this.id,
    required this.topicKey,
    required this.title,
    required this.rows,
    required this.updatedAtMs,
    this.authorUid = 'admin',
  });

  /// Topic keys matching tabs in Study Notes:
  /// `osi`, `subnet`, `ports`, `ios`, `vlan`, `routing`.
  final String topicKey;
  final String id;
  final String title;
  final List<List<String>> rows;
  final int updatedAtMs;
  final String authorUid;

  Map<String, dynamic> toJson() => {
    'id': id,
    'topicKey': topicKey,
    'title': title,
    'rows': rows.map((r) => {'cells': r}).toList(),
    'updatedAtMs': updatedAtMs,
    'authorUid': authorUid,
  };

  factory RemoteStudyNote.fromJson(String docId, Map<String, dynamic> json) {
    final parsedRows = <List<String>>[];
    final rawRows = json['rows'];
    if (rawRows is List) {
      for (final item in rawRows) {
        if (item is Map && item['cells'] is List) {
          parsedRows.add(
            (item['cells'] as List).map((c) => c.toString()).toList(),
          );
        } else if (item is List) {
          parsedRows.add(item.map((c) => c.toString()).toList());
        }
      }
    }
    return RemoteStudyNote(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : docId,
      topicKey: (json['topicKey'] as String? ?? 'ios').trim(),
      title: (json['title'] as String? ?? 'Supplemental Note').trim(),
      rows: parsedRows,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
      authorUid: (json['authorUid'] as String? ?? 'admin').trim(),
    );
  }
}

abstract class StudyNotesStore {
  Future<List<RemoteStudyNote>> listNotes();
  Future<void> saveNote(RemoteStudyNote note);
  Future<void> deleteNote(String id);
}

class FirestoreStudyNotesStore implements StudyNotesStore {
  static const _collection = 'studyNotes';

  @override
  Future<List<RemoteStudyNote>> listNotes() async {
    if (Firebase.apps.isEmpty) return const [];
    final snap = await FirebaseFirestore.instance
        .collection(_collection)
        .orderBy('updatedAtMs', descending: true)
        .limit(60)
        .get();
    return snap.docs
        .map((doc) => RemoteStudyNote.fromJson(doc.id, doc.data()))
        .toList(growable: false);
  }

  @override
  Future<void> saveNote(RemoteStudyNote note) async {
    if (Firebase.apps.isEmpty) return;
    await FirebaseFirestore.instance
        .collection(_collection)
        .doc(note.id)
        .set(note.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteNote(String id) async {
    if (Firebase.apps.isEmpty) return;
    await FirebaseFirestore.instance.collection(_collection).doc(id).delete();
  }
}

class StudyNotesService extends ChangeNotifier {
  StudyNotesService._();

  static final StudyNotesService instance = StudyNotesService._();

  static const topicLabels = <String, String>{
    'osi': 'Cabling & OSI',
    'subnet': 'IP & Binary',
    'ports': 'Ports & DHCP',
    'ios': 'Cisco IOS CLI',
    'vlan': 'VLANs & Switch',
    'routing': 'Routing & ACLs',
  };

  StudyNotesStore _store = FirestoreStudyNotesStore();
  List<RemoteStudyNote> _notes = const [];

  List<RemoteStudyNote> get notes => List.unmodifiable(_notes);

  @visibleForTesting
  void configureForTesting({StudyNotesStore? store}) {
    if (store != null) _store = store;
  }

  @visibleForTesting
  void resetForTesting() {
    _store = FirestoreStudyNotesStore();
    _notes = const [];
  }

  Future<List<RemoteStudyNote>> fetchNotes() async {
    try {
      _notes = await _store.listNotes();
      notifyListeners();
    } catch (error) {
      debugPrint('StudyNotes fetch failed: $error');
    }
    return _notes;
  }

  List<List<String>> extraRowsForTopic(String topicKey) {
    final rows = <List<String>>[];
    for (final note in _notes) {
      if (note.topicKey == topicKey) {
        rows.addAll(note.rows);
      }
    }
    return rows;
  }

  Future<RemoteStudyNote> publishNote({
    required String topicKey,
    required String title,
    required List<List<String>> rows,
    String authorUid = 'admin',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final note = RemoteStudyNote(
      id: 'note_${topicKey}_$now',
      topicKey: topicKey,
      title: title.trim(),
      rows: rows,
      updatedAtMs: now,
      authorUid: authorUid,
    );
    await _store.saveNote(note);
    _notes = [note, ..._notes.where((n) => n.id != note.id)];
    notifyListeners();
    return note;
  }

  Future<void> deleteNote(String id) async {
    await _store.deleteNote(id);
    _notes = _notes.where((n) => n.id != id).toList();
    notifyListeners();
  }
}

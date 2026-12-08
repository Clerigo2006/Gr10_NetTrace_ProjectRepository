import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/services/security_report_service.dart';

class _ReportStore implements SecurityReportStore {
  String? reporterUid;
  String? category;
  String? details;
  String? reportedPlayer;
  Object? failure;

  @override
  Future<void> create({
    required String reporterUid,
    required String category,
    required String details,
    String? reportedPlayer,
  }) async {
    if (failure case final error?) throw error;
    this
      ..reporterUid = reporterUid
      ..category = category
      ..details = details
      ..reportedPlayer = reportedPlayer;
  }
}

void main() {
  final service = SecurityReportService.instance;
  late _ReportStore store;

  setUp(() {
    store = _ReportStore();
    service
      ..resetForTesting()
      ..configureForTesting(store: store, uidReader: () => 'player-1');
  });

  tearDown(service.resetForTesting);

  test('submits a trimmed report for the authenticated account', () async {
    await service.submit(
      category: 'account_access',
      details: '  I saw a sign-in I did not start.  ',
    );

    expect(store.reporterUid, 'player-1');
    expect(store.category, 'account_access');
    expect(store.details, 'I saw a sign-in I did not start.');
  });

  test('rejects unauthenticated, invalid category, and short reports', () async {
    service.configureForTesting(uidReader: () => null);
    await expectLater(
      service.submit(
        category: 'account_access',
        details: 'I saw a sign-in I did not start.',
      ),
      throwsA(isA<StateError>()),
    );

    service.configureForTesting(uidReader: () => 'player-1');
    await expectLater(
      service.submit(category: 'unknown', details: 'A report with enough detail.'),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      service.submit(category: 'other', details: 'Too short.'),
      throwsA(isA<ArgumentError>()),
    );
    expect(store.reporterUid, isNull);
  });

  test('surfaces storage failures to the caller', () async {
    store.failure = StateError('store unavailable');
    await expectLater(
      service.submit(
        category: 'other',
        details: 'I found a problem when opening the profile screen.',
      ),
      throwsA(isA<StateError>()),
    );
  });
}

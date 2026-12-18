import 'package:field_visits/models/visit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Visit round-trips through JSON', () {
    final visit = Visit(
      id: 'abc',
      shopName: 'City Spares',
      outcome: VisitOutcome.followUp,
      note: 'Call back Friday',
      visitedAt: DateTime.utc(2026, 3, 18, 9, 0),
      syncStatus: SyncStatus.failed,
      syncAttempts: 2,
      lastSyncError: 'timeout',
      photoFile: 'abc.jpg',
    );

    final restored = Visit.fromJson(visit.toJson());
    expect(restored, visit);
  });
}

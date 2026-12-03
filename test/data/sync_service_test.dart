import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/data/sync/sync_service.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/profile.dart';
import 'package:vital_kin/domain/sync/sync_models.dart';

void main() {
  test('本機寫入進 Outbox，推送成功後標記已同步', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final remote = _FakeRemote();

    await DriftProfileRepository(db).save(
      const Profile(id: 'p', name: '王大明'),
    );
    await DriftBpReadingRepository(db).save(
      BpReading(
        id: 'b1',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 3),
        systolic: 132,
        diastolic: 84,
      ),
    );

    final service = SyncService(db, remote);
    expect(await service.pendingCount(), 2);

    expect(await service.pushPending(), 2);
    expect(remote.pushed, hasLength(2));
    expect(
      remote.pushed.map((c) => c.entityType),
      containsAll(<String>['profile', 'bp_reading']),
    );
    expect(await service.pendingCount(), 0);

    expect(await service.pushPending(), 0);
  });

  test('刪除會排入 delete 操作', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final remote = _FakeRemote();
    final bp = DriftBpReadingRepository(db);
    await DriftProfileRepository(db).save(
      const Profile(id: 'p', name: '王大明'),
    );
    await bp.save(
      BpReading(
        id: 'b1',
        profileId: 'p',
        measuredAt: DateTime.utc(2026, 12, 3),
        systolic: 132,
        diastolic: 84,
      ),
    );
    await bp.delete('b1');

    await SyncService(db, remote).pushPending();
    final deleteChange =
        remote.pushed.lastWhere((c) => c.entityId == 'b1');
    expect(deleteChange.operation, 'delete');
  });
}

class _FakeRemote implements SyncRemote {
  List<SyncChange> pushed = <SyncChange>[];

  @override
  Future<void> push(List<SyncChange> changes) async {
    pushed = changes;
  }
}

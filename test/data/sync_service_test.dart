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

  test('push 會帶完整欄位', () async {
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

    await SyncService(db, remote).pushPending();
    final bp = remote.pushed.firstWhere((c) => c.entityType == 'bp_reading');
    expect(bp.payload?['systolic'], 132);
    expect(bp.payload?['diastolic'], 84);
  });

  test('pull 以 updatedAt 做 LWW', () async {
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

    final future = DateTime.now().toUtc().add(const Duration(hours: 1));
    remote.pulled = <SyncChange>[
      SyncChange(
        entityType: 'bp_reading',
        entityId: 'b1',
        operation: 'upsert',
        changedAt: future,
        payload: <String, dynamic>{
          'id': 'b1',
          'profileId': 'p',
          'measuredAt': DateTime.utc(2026, 12, 3).toIso8601String(),
          'systolic': 150,
          'diastolic': 95,
          'updatedAt': future.toIso8601String(),
        },
      ),
    ];

    expect(await SyncService(db, remote).pull(), 1);
    final readings = await DriftBpReadingRepository(db).listForProfile('p');
    expect(readings.single.systolic, 150);
  });

  test('pull 較舊的伺服器資料不會覆蓋本機', () async {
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

    remote.pulled = <SyncChange>[
      SyncChange(
        entityType: 'bp_reading',
        entityId: 'b1',
        operation: 'upsert',
        changedAt: DateTime.utc(2000),
        payload: <String, dynamic>{
          'id': 'b1',
          'profileId': 'p',
          'measuredAt': DateTime.utc(2026, 12, 3).toIso8601String(),
          'systolic': 99,
          'diastolic': 60,
          'updatedAt': DateTime.utc(2000).toIso8601String(),
        },
      ),
    ];

    expect(await SyncService(db, remote).pull(), 0);
    final readings = await DriftBpReadingRepository(db).listForProfile('p');
    expect(readings.single.systolic, 132);
  });

  test('pull 的刪除會軟刪除本機資料', () async {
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

    final future = DateTime.now().toUtc().add(const Duration(hours: 1));
    remote.pulled = <SyncChange>[
      SyncChange(
        entityType: 'bp_reading',
        entityId: 'b1',
        operation: 'delete',
        changedAt: future,
        payload: <String, dynamic>{
          'id': 'b1',
          'profileId': 'p',
          'measuredAt': DateTime.utc(2026, 12, 3).toIso8601String(),
          'systolic': 132,
          'diastolic': 84,
          'updatedAt': future.toIso8601String(),
          'deletedAt': future.toIso8601String(),
        },
      ),
    ];

    expect(await SyncService(db, remote).pull(), 1);
    expect(await DriftBpReadingRepository(db).listForProfile('p'), isEmpty);
  });
  test('第二次 pull 會帶上次游標', () async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final remote = _FakeRemote();
    final service = SyncService(db, remote);

    await service.pull();
    await service.pull();

    expect(remote.sinceCalls.first, isNull);
    expect(remote.sinceCalls.last, isNotNull);
    expect(await service.lastPulledAt(), isNotNull);
  });
}

class _FakeRemote implements SyncRemote {
  List<SyncChange> pushed = <SyncChange>[];
  List<SyncChange> pulled = <SyncChange>[];
  List<DateTime?> sinceCalls = <DateTime?>[];

  @override
  Future<void> push(List<SyncChange> changes) async {
    pushed = changes;
  }

  @override
  Future<List<SyncChange>> pull({DateTime? since}) async {
    sinceCalls.add(since);
    return pulled;
  }
}

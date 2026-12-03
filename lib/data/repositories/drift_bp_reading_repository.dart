import 'package:drift/drift.dart';

import '../../domain/entities/bp_reading.dart';
import '../../domain/repositories/bp_reading_repository.dart';
import '../local/app_database.dart';
import '../sync/outbox.dart';

class DriftBpReadingRepository implements BpReadingRepository {
  DriftBpReadingRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<BpReading>> listForProfile(
    String profileId, {
    DateTime? from,
    DateTime? to,
    int? limit,
  }) async {
    final query = _db.select(_db.bpReadings)
      ..where((t) => t.profileId.equals(profileId) & t.deletedAt.isNull())
      ..orderBy(<OrderingTerm Function($BpReadingsTable)>[
        (t) => OrderingTerm.desc(t.measuredAt),
      ]);
    if (from != null) query.where((t) => t.measuredAt.isBiggerOrEqualValue(from));
    if (to != null) query.where((t) => t.measuredAt.isSmallerOrEqualValue(to));
    if (limit != null) query.limit(limit);

    final rows = await query.get();
    return rows.map(_toEntity).toList();
  }

  @override
  Future<BpReading?> latestForProfile(String profileId) async {
    final row = await (_db.select(_db.bpReadings)
          ..where((t) => t.profileId.equals(profileId) & t.deletedAt.isNull())
          ..orderBy(<OrderingTerm Function($BpReadingsTable)>[
            (t) => OrderingTerm.desc(t.measuredAt),
          ])
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<void> save(BpReading reading) async {
    final now = DateTime.now().toUtc();
    final exists = await (_db.select(_db.bpReadings)
          ..where((t) => t.id.equals(reading.id)))
        .getSingleOrNull();

    await _db.transaction(() async {
      await _db.into(_db.bpReadings).insertOnConflictUpdate(
            BpReadingsCompanion(
              id: Value(reading.id),
              profileId: Value(reading.profileId),
              measuredAt: Value(reading.measuredAt.toUtc()),
              systolic: Value(reading.systolic),
              diastolic: Value(reading.diastolic),
              pulse: Value(reading.pulse),
              arm: Value(reading.arm),
              posture: Value(reading.posture),
              medicationTaken: Value(reading.medicationTaken),
              note: Value(reading.note),
              source: Value(reading.source.name),
              isOutlier: Value(reading.isOutlier),
              isBackfilled: Value(reading.isBackfilled),
              enteredByAccountId: Value(reading.enteredByAccountId),
              createdAt: Value(exists?.createdAt ?? now),
              updatedAt: Value(now),
            ),
          );
      await enqueueSyncChange(
        _db,
        entityType: 'bp_reading',
        entityId: reading.id,
        operation: 'upsert',
      );
    });
  }

  @override
  Future<void> delete(String id) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.bpReadings)..where((t) => t.id.equals(id))).write(
        BpReadingsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await enqueueSyncChange(
        _db,
        entityType: 'bp_reading',
        entityId: id,
        operation: 'delete',
      );
    });
  }

  @override
  Future<bool> hasReadingWithin(
    String profileId,
    DateTime measuredAt, {
    Duration window = const Duration(seconds: 60),
  }) async {
    final row = await (_db.select(_db.bpReadings)
          ..where(
            (t) =>
                t.profileId.equals(profileId) &
                t.deletedAt.isNull() &
                t.measuredAt.isBiggerOrEqualValue(
                  measuredAt.subtract(window).toUtc(),
                ) &
                t.measuredAt.isSmallerOrEqualValue(
                  measuredAt.add(window).toUtc(),
                ),
          )
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  BpReading _toEntity(BpReadingRow row) => BpReading(
        id: row.id,
        profileId: row.profileId,
        measuredAt: row.measuredAt,
        systolic: row.systolic,
        diastolic: row.diastolic,
        pulse: row.pulse,
        arm: row.arm,
        posture: row.posture,
        medicationTaken: row.medicationTaken,
        note: row.note,
        source: ReadingSource.fromStorage(row.source),
        isOutlier: row.isOutlier,
        isBackfilled: row.isBackfilled,
        enteredByAccountId: row.enteredByAccountId,
      );
}

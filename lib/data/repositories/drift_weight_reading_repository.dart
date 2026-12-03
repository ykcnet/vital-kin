import 'package:drift/drift.dart';

import '../../domain/entities/bp_reading.dart';
import '../../domain/entities/weight_reading.dart';
import '../../domain/repositories/weight_reading_repository.dart';
import '../local/app_database.dart';
import '../sync/outbox.dart';

class DriftWeightReadingRepository implements WeightReadingRepository {
  DriftWeightReadingRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<WeightReading>> listForProfile(
    String profileId, {
    DateTime? from,
    DateTime? to,
    int? limit,
  }) async {
    final query = _db.select(_db.weightReadings)
      ..where((t) => t.profileId.equals(profileId) & t.deletedAt.isNull())
      ..orderBy(<OrderingTerm Function($WeightReadingsTable)>[
        (t) => OrderingTerm.desc(t.measuredAt),
      ]);
    if (from != null) query.where((t) => t.measuredAt.isBiggerOrEqualValue(from));
    if (to != null) query.where((t) => t.measuredAt.isSmallerOrEqualValue(to));
    if (limit != null) query.limit(limit);

    final rows = await query.get();
    return rows.map(_toEntity).toList();
  }

  @override
  Future<WeightReading?> latestForProfile(String profileId) async {
    final row = await (_db.select(_db.weightReadings)
          ..where((t) => t.profileId.equals(profileId) & t.deletedAt.isNull())
          ..orderBy(<OrderingTerm Function($WeightReadingsTable)>[
            (t) => OrderingTerm.desc(t.measuredAt),
          ])
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<void> save(WeightReading reading) async {
    final now = DateTime.now().toUtc();
    final exists = await (_db.select(_db.weightReadings)
          ..where((t) => t.id.equals(reading.id)))
        .getSingleOrNull();

    await _db.transaction(() async {
      await _db.into(_db.weightReadings).insertOnConflictUpdate(
            WeightReadingsCompanion(
              id: Value(reading.id),
              profileId: Value(reading.profileId),
              measuredAt: Value(reading.measuredAt.toUtc()),
              weightKg: Value(reading.weightKg),
              bodyFatPct: Value(reading.bodyFatPct),
              isFasting: Value(reading.isFasting),
              note: Value(reading.note),
              source: Value(reading.source.name),
              enteredByAccountId: Value(reading.enteredByAccountId),
              createdAt: Value(exists?.createdAt ?? now),
              updatedAt: Value(now),
            ),
          );
      await enqueueSyncChange(
        _db,
        entityType: 'weight_reading',
        entityId: reading.id,
        operation: 'upsert',
      );
    });
  }

  @override
  Future<void> delete(String id) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.weightReadings)..where((t) => t.id.equals(id)))
          .write(
        WeightReadingsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await enqueueSyncChange(
        _db,
        entityType: 'weight_reading',
        entityId: id,
        operation: 'delete',
      );
    });
  }

  WeightReading _toEntity(WeightReadingRow row) => WeightReading(
        id: row.id,
        profileId: row.profileId,
        measuredAt: row.measuredAt,
        weightKg: row.weightKg,
        bodyFatPct: row.bodyFatPct,
        isFasting: row.isFasting,
        note: row.note,
        source: ReadingSource.fromStorage(row.source),
        enteredByAccountId: row.enteredByAccountId,
      );
}

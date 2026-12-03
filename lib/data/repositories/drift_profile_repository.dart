import 'package:drift/drift.dart';

import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/rules/blood_pressure.dart';
import '../local/app_database.dart';
import '../sync/outbox.dart';

class DriftProfileRepository implements ProfileRepository {
  DriftProfileRepository(this._db);

  final AppDatabase _db;

  @override
  Future<Profile?> get() async {
    final row = await (_db.select(_db.profiles)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy(<OrderingTerm Function($ProfilesTable)>[
            (t) => OrderingTerm.asc(t.createdAt),
          ])
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<void> save(Profile profile) async {
    final now = DateTime.now().toUtc();
    final exists = await (_db.select(_db.profiles)
          ..where((t) => t.id.equals(profile.id)))
        .getSingleOrNull();

    await _db.transaction(() async {
      await _db.into(_db.profiles).insertOnConflictUpdate(
            ProfilesCompanion(
              id: Value(profile.id),
              name: Value(profile.name),
              birthYear: Value(profile.birthYear),
              sex: Value(profile.sex.name),
              heightCm: Value(profile.heightCm),
              targetWeightKg: Value(profile.targetWeightKg),
              targetSbp: Value(profile.targetSbp),
              targetDbp: Value(profile.targetDbp),
              elderMode: Value(profile.elderMode),
              quietStart: Value(profile.quietStart),
              quietEnd: Value(profile.quietEnd),
              bpStandard: Value(profile.bpStandard.name),
              createdAt: Value(exists?.createdAt ?? now),
              updatedAt: Value(now),
            ),
          );
      await enqueueSyncChange(
        _db,
        entityType: 'profile',
        entityId: profile.id,
        operation: 'upsert',
      );
    });
  }

  Profile _toEntity(ProfileRow row) => Profile(
        id: row.id,
        name: row.name,
        birthYear: row.birthYear,
        sex: Sex.fromStorage(row.sex),
        heightCm: row.heightCm,
        targetWeightKg: row.targetWeightKg,
        targetSbp: row.targetSbp,
        targetDbp: row.targetDbp,
        elderMode: row.elderMode,
        quietStart: row.quietStart,
        quietEnd: row.quietEnd,
        bpStandard: BpStandard.values.firstWhere(
          (standard) => standard.name == row.bpStandard,
          orElse: () => BpStandard.taiwanHome,
        ),
      );
}

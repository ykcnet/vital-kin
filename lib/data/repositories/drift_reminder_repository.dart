import 'package:drift/drift.dart';

import '../../domain/entities/reminder.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../local/app_database.dart';
import '../sync/outbox.dart';

class DriftReminderRepository implements ReminderRepository {
  DriftReminderRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> ensureDefaults(String profileId) async {
    final now = DateTime.now().toUtc();
    for (final type in ReminderType.values) {
      final exists = await (_db.select(_db.reminders)
            ..where(
              (t) =>
                  t.profileId.equals(profileId) &
                  t.type.equals(type.storageValue) &
                  t.deletedAt.isNull(),
            ))
          .getSingleOrNull();
      if (exists != null) continue;

      await _db.into(_db.reminders).insertOnConflictUpdate(
            RemindersCompanion(
              id: Value('${profileId}_${type.storageValue}'),
              profileId: Value(profileId),
              type: Value(type.storageValue),
              timeOfDay: Value(type.timeLabel),
              enabled: const Value(true),
              createdAt: Value(now),
              updatedAt: Value(now),
              deletedAt: const Value(null),
            ),
          );
      await enqueueSyncChange(
        _db,
        entityType: 'reminder',
        entityId: '${profileId}_${type.storageValue}',
        operation: 'upsert',
      );
    }
  }

  @override
  Future<List<Reminder>> listForProfile(String profileId) async {
    final rows = await (_db.select(_db.reminders)
          ..where((t) => t.profileId.equals(profileId) & t.deletedAt.isNull()))
        .get();
    final reminders = <Reminder>[];
    for (final row in rows) {
      final type = ReminderType.fromStorage(row.type);
      if (type == null) continue;
      reminders.add(
        Reminder(
          id: row.id,
          profileId: row.profileId,
          type: type,
          enabled: row.enabled,
          timeOfDay: row.timeOfDay,
        ),
      );
    }
    reminders.sort((a, b) => a.type.index.compareTo(b.type.index));
    return reminders;
  }

  @override
  Future<void> setEnabled(
    String profileId,
    ReminderType type,
    bool enabled,
  ) async {
    final now = DateTime.now().toUtc();
    final updated = await (_db.update(_db.reminders)
          ..where(
            (t) =>
                t.profileId.equals(profileId) &
                t.type.equals(type.storageValue) &
                t.deletedAt.isNull(),
          ))
        .write(
      RemindersCompanion(
        enabled: Value(enabled),
        updatedAt: Value(now),
      ),
    );
    if (updated == 0) {
      await ensureDefaults(profileId);
      await setEnabled(profileId, type, enabled);
      return;
    }
    await enqueueSyncChange(
      _db,
      entityType: 'reminder',
      entityId: '${profileId}_${type.storageValue}',
      operation: 'upsert',
    );
  }

  @override
  Future<void> setTime(
    String profileId,
    ReminderType type,
    String timeOfDay,
  ) async {
    final now = DateTime.now().toUtc();
    final updated = await (_db.update(_db.reminders)
          ..where(
            (t) =>
                t.profileId.equals(profileId) &
                t.type.equals(type.storageValue) &
                t.deletedAt.isNull(),
          ))
        .write(
      RemindersCompanion(
        timeOfDay: Value(timeOfDay),
        updatedAt: Value(now),
      ),
    );
    if (updated == 0) {
      await ensureDefaults(profileId);
      await setTime(profileId, type, timeOfDay);
      return;
    }
    await enqueueSyncChange(
      _db,
      entityType: 'reminder',
      entityId: '${profileId}_${type.storageValue}',
      operation: 'upsert',
    );
  }
}

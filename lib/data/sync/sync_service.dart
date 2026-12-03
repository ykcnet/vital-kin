import 'package:drift/drift.dart';

import '../../domain/sync/sync_models.dart';
import '../local/app_database.dart';

/// 把本機 Outbox 推給遠端，並把遠端變更以 LWW 套回本機。
class SyncService {
  SyncService(this._db, this._remote);

  final AppDatabase _db;
  final SyncRemote _remote;

  Future<int> pushPending({int limit = 100}) async {
    final rows = await (_db.select(_db.syncOutbox)
          ..where((t) => t.syncedAt.isNull())
          ..orderBy(<OrderingTerm Function($SyncOutboxTable)>[
            (t) => OrderingTerm.asc(t.changedAt),
          ])
          ..limit(limit))
        .get();
    if (rows.isEmpty) return 0;

    final changes = <SyncChange>[];
    for (final row in rows) {
      changes.add(
        SyncChange(
          entityType: row.entityType,
          entityId: row.entityId,
          operation: row.operation,
          changedAt: row.changedAt,
          payload: await _buildPayload(row),
        ),
      );
    }

    await _remote.push(changes);

    final now = DateTime.now().toUtc();
    await (_db.update(_db.syncOutbox)
          ..where((t) => t.id.isIn(rows.map((row) => row.id))))
        .write(SyncOutboxCompanion(syncedAt: Value(now)));
    return rows.length;
  }

  Future<int> pull() async {
    final cursor = await (_db.select(_db.syncState)
          ..where((t) => t.id.equals('cursor')))
        .getSingleOrNull();
    final changes = await _remote.pull(since: cursor?.lastPulledAt);
    var applied = 0;
    for (final change in changes) {
      if (await _apply(change)) applied++;
    }

    final now = DateTime.now().toUtc();
    await _db.into(_db.syncState).insertOnConflictUpdate(
          SyncStateCompanion(
            id: const Value('cursor'),
            lastPulledAt: Value(now),
          ),
        );
    return applied;
  }

  /// 上傳待同步並下載遠端變更。
  Future<({int pushed, int pulled})> sync() async {
    final pushed = await pushPending();
    final pulled = await pull();
    return (pushed: pushed, pulled: pulled);
  }

  Future<int> pendingCount() async {
    final rows = await (_db.select(_db.syncOutbox)
          ..where((t) => t.syncedAt.isNull()))
        .get();
    return rows.length;
  }

  Future<DateTime?> lastPulledAt() async {
    final state = await (_db.select(_db.syncState)
          ..where((t) => t.id.equals('cursor')))
        .getSingleOrNull();
    return state?.lastPulledAt;
  }

  Future<Map<String, dynamic>?> _buildPayload(SyncOutboxRow row) async {
    switch (row.entityType) {
      case 'profile':
        final profile = await (_db.select(_db.profiles)
              ..where((t) => t.id.equals(row.entityId)))
            .getSingleOrNull();
        if (profile == null) return null;
        return <String, dynamic>{
          'id': profile.id,
          'name': profile.name,
          'birthYear': profile.birthYear,
          'sex': profile.sex,
          'heightCm': profile.heightCm,
          'targetWeightKg': profile.targetWeightKg,
          'targetSbp': profile.targetSbp,
          'targetDbp': profile.targetDbp,
          'elderMode': profile.elderMode,
          'quietStart': profile.quietStart,
          'quietEnd': profile.quietEnd,
          'bpStandard': profile.bpStandard,
          'createdAt': profile.createdAt.toIso8601String(),
          'updatedAt': profile.updatedAt.toIso8601String(),
          'deletedAt': profile.deletedAt?.toIso8601String(),
        };
      case 'bp_reading':
        final reading = await (_db.select(_db.bpReadings)
              ..where((t) => t.id.equals(row.entityId)))
            .getSingleOrNull();
        if (reading == null) return null;
        return <String, dynamic>{
          'id': reading.id,
          'profileId': reading.profileId,
          'measuredAt': reading.measuredAt.toIso8601String(),
          'systolic': reading.systolic,
          'diastolic': reading.diastolic,
          'pulse': reading.pulse,
          'arm': reading.arm,
          'posture': reading.posture,
          'medicationTaken': reading.medicationTaken,
          'note': reading.note,
          'source': reading.source,
          'isOutlier': reading.isOutlier,
          'isBackfilled': reading.isBackfilled,
          'createdAt': reading.createdAt.toIso8601String(),
          'updatedAt': reading.updatedAt.toIso8601String(),
          'deletedAt': reading.deletedAt?.toIso8601String(),
        };
      case 'weight_reading':
        final reading = await (_db.select(_db.weightReadings)
              ..where((t) => t.id.equals(row.entityId)))
            .getSingleOrNull();
        if (reading == null) return null;
        return <String, dynamic>{
          'id': reading.id,
          'profileId': reading.profileId,
          'measuredAt': reading.measuredAt.toIso8601String(),
          'weightKg': reading.weightKg,
          'bodyFatPct': reading.bodyFatPct,
          'isFasting': reading.isFasting,
          'note': reading.note,
          'source': reading.source,
          'createdAt': reading.createdAt.toIso8601String(),
          'updatedAt': reading.updatedAt.toIso8601String(),
          'deletedAt': reading.deletedAt?.toIso8601String(),
        };
      case 'reminder':
        final reminder = await (_db.select(_db.reminders)
              ..where((t) => t.id.equals(row.entityId)))
            .getSingleOrNull();
        if (reminder == null) return null;
        return <String, dynamic>{
          'id': reminder.id,
          'profileId': reminder.profileId,
          'type': reminder.type,
          'timeOfDay': reminder.timeOfDay,
          'daysOfWeek': reminder.daysOfWeek,
          'enabled': reminder.enabled,
          'createdAt': reminder.createdAt.toIso8601String(),
          'updatedAt': reminder.updatedAt.toIso8601String(),
          'deletedAt': reminder.deletedAt?.toIso8601String(),
        };
      default:
        return null;
    }
  }

  Future<bool> _apply(SyncChange change) async {
    final payload = change.payload;
    if (payload == null) return false;
    switch (change.entityType) {
      case 'profile':
        return _applyProfile(payload);
      case 'bp_reading':
        return _applyBpReading(payload);
      case 'weight_reading':
        return _applyWeightReading(payload);
      case 'reminder':
        return _applyReminder(payload);
      default:
        return false;
    }
  }

  Future<bool> _applyProfile(Map<String, dynamic> payload) async {
    final id = payload['id'] as String;
    final incoming = _date(payload['updatedAt']);
    if (incoming == null) return false;
    final local = await (_db.select(_db.profiles)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (!_isNewer(incoming, local?.updatedAt)) return false;

    await _db.into(_db.profiles).insertOnConflictUpdate(
          ProfilesCompanion(
            id: Value(id),
            name: Value(payload['name'] as String),
            birthYear: Value(_int(payload['birthYear'])),
            sex: Value(payload['sex'] as String? ?? 'unspecified'),
            heightCm: Value(_int(payload['heightCm'])),
            targetWeightKg: Value(_double(payload['targetWeightKg'])),
            targetSbp: Value(_int(payload['targetSbp']) ?? 130),
            targetDbp: Value(_int(payload['targetDbp']) ?? 80),
            elderMode: Value(payload['elderMode'] as bool? ?? false),
            quietStart: Value(payload['quietStart'] as String?),
            quietEnd: Value(payload['quietEnd'] as String?),
            bpStandard: Value(payload['bpStandard'] as String? ?? 'taiwanHome'),
            createdAt: Value(local?.createdAt ?? _date(payload['createdAt']) ?? incoming),
            updatedAt: Value(incoming),
            deletedAt: Value(_date(payload['deletedAt'])),
          ),
        );
    return true;
  }

  Future<bool> _applyBpReading(Map<String, dynamic> payload) async {
    final id = payload['id'] as String;
    final incoming = _date(payload['updatedAt']);
    if (incoming == null) return false;
    final local = await (_db.select(_db.bpReadings)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (!_isNewer(incoming, local?.updatedAt)) return false;

    await _db.into(_db.bpReadings).insertOnConflictUpdate(
          BpReadingsCompanion(
            id: Value(id),
            profileId: Value(payload['profileId'] as String),
            measuredAt: Value(_date(payload['measuredAt'])!),
            systolic: Value(_int(payload['systolic'])!),
            diastolic: Value(_int(payload['diastolic'])!),
            pulse: Value(_int(payload['pulse'])),
            arm: Value(payload['arm'] as String?),
            posture: Value(payload['posture'] as String?),
            medicationTaken: Value(payload['medicationTaken'] as bool?),
            note: Value(payload['note'] as String?),
            source: Value(payload['source'] as String? ?? 'manual'),
            isOutlier: Value(payload['isOutlier'] as bool? ?? false),
            isBackfilled: Value(payload['isBackfilled'] as bool? ?? false),
            createdAt: Value(local?.createdAt ?? _date(payload['createdAt']) ?? incoming),
            updatedAt: Value(incoming),
            deletedAt: Value(_date(payload['deletedAt'])),
          ),
        );
    return true;
  }

  Future<bool> _applyWeightReading(Map<String, dynamic> payload) async {
    final id = payload['id'] as String;
    final incoming = _date(payload['updatedAt']);
    if (incoming == null) return false;
    final local = await (_db.select(_db.weightReadings)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (!_isNewer(incoming, local?.updatedAt)) return false;

    await _db.into(_db.weightReadings).insertOnConflictUpdate(
          WeightReadingsCompanion(
            id: Value(id),
            profileId: Value(payload['profileId'] as String),
            measuredAt: Value(_date(payload['measuredAt'])!),
            weightKg: Value(_double(payload['weightKg'])!),
            bodyFatPct: Value(_double(payload['bodyFatPct'])),
            isFasting: Value(payload['isFasting'] as bool?),
            note: Value(payload['note'] as String?),
            source: Value(payload['source'] as String? ?? 'manual'),
            createdAt: Value(local?.createdAt ?? _date(payload['createdAt']) ?? incoming),
            updatedAt: Value(incoming),
            deletedAt: Value(_date(payload['deletedAt'])),
          ),
        );
    return true;
  }

  Future<bool> _applyReminder(Map<String, dynamic> payload) async {
    final id = payload['id'] as String;
    final incoming = _date(payload['updatedAt']);
    if (incoming == null) return false;
    final local = await (_db.select(_db.reminders)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (!_isNewer(incoming, local?.updatedAt)) return false;

    await _db.into(_db.reminders).insertOnConflictUpdate(
          RemindersCompanion(
            id: Value(id),
            profileId: Value(payload['profileId'] as String),
            type: Value(payload['type'] as String),
            timeOfDay: Value(payload['timeOfDay'] as String),
            daysOfWeek: Value(payload['daysOfWeek'] as String?),
            enabled: Value(payload['enabled'] as bool? ?? true),
            createdAt: Value(local?.createdAt ?? _date(payload['createdAt']) ?? incoming),
            updatedAt: Value(incoming),
            deletedAt: Value(_date(payload['deletedAt'])),
          ),
        );
    return true;
  }

  bool _isNewer(DateTime incoming, DateTime? local) {
    if (local == null) return true;
    return incoming.isAfter(local);
  }

  DateTime? _date(Object? value) {
    if (value is! String) return null;
    return DateTime.tryParse(value)?.toUtc();
  }

  int? _int(Object? value) {
    if (value is int) return value;
    return int.tryParse('$value');
  }

  double? _double(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value');
  }
}

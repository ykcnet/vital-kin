import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../../core/backup/backup_crypto.dart';
import '../../domain/entities/bp_reading.dart';
import '../../domain/entities/profile.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/weight_reading.dart';
import '../../domain/repositories/bp_reading_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../../domain/repositories/weight_reading_repository.dart';
import '../../domain/rules/blood_pressure.dart';
import '../local/app_database.dart';

const String _format = 'vital_kin_backup';
const int _formatVersion = 1;

/// F-12 手動備份／還原：加密 JSON（個人資料、血壓、體重、提醒）。
class BackupService {
  BackupService(
    this._db,
    this._profiles,
    this._bpReadings,
    this._weightReadings,
    this._reminders,
  );

  final AppDatabase _db;
  final ProfileRepository _profiles;
  final BpReadingRepository _bpReadings;
  final WeightReadingRepository _weightReadings;
  final ReminderRepository _reminders;

  Future<File> export({
    required String password,
    Directory? directory,
  }) async {
    final profile = await _profiles.get();
    if (profile == null) throw StateError('尚未建立個人資料');

    await _reminders.ensureDefaults(profile.id);
    final payload = <String, Object?>{
      'format': _format,
      'version': _formatVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'profile': _profileToJson(profile),
      'bpReadings': <Map<String, Object?>>[
        for (final r in await _bpReadings.listForProfile(profile.id))
          _bpToJson(r),
      ],
      'weightReadings': <Map<String, Object?>>[
        for (final r in await _weightReadings.listForProfile(profile.id))
          _weightToJson(r),
      ],
      'reminders': <Map<String, Object?>>[
        for (final r in await _reminders.listForProfile(profile.id))
          <String, Object?>{
            'type': r.type.storageValue,
            'enabled': r.enabled,
          },
      ],
    };

    final encrypted = await BackupCrypto.encrypt(
      plain: utf8.encode(jsonEncode(payload)),
      password: password,
    );
    final targetDirectory = directory ?? await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';
    final file = File('${targetDirectory.path}/vital_kin_$stamp.vkbak');
    await file.writeAsBytes(encrypted, flush: true);
    return file;
  }

  Future<void> restore({
    required Uint8List bytes,
    required String password,
  }) async {
    final clear = await BackupCrypto.decrypt(data: bytes, password: password);
    final payload = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    if (payload['format'] != _format || payload['version'] != _formatVersion) {
      throw const FormatException('不支援的備份格式');
    }

    final profileJson = payload['profile'] as Map<String, dynamic>?;
    if (profileJson == null) throw const FormatException('備份缺少個人資料');
    final profile = _profileFromJson(profileJson);

    final bpReadings = <BpReading>[
      for (final item in (payload['bpReadings'] as List<dynamic>? ?? const []))
        _bpFromJson(item as Map<String, dynamic>),
    ];
    final weightReadings = <WeightReading>[
      for (final item
          in (payload['weightReadings'] as List<dynamic>? ?? const []))
        _weightFromJson(item as Map<String, dynamic>),
    ];
    final reminderStates = <(ReminderType, bool)>[];
    for (final item in (payload['reminders'] as List<dynamic>? ?? const [])) {
      final map = item as Map<String, dynamic>;
      final type = ReminderType.fromStorage(map['type'] as String? ?? '');
      if (type != null) {
        reminderStates.add((type, map['enabled'] as bool? ?? true));
      }
    }

    await _db.transaction(() async {
      await _db.delete(_db.bpReadings).go();
      await _db.delete(_db.weightReadings).go();
      await _db.delete(_db.reminders).go();
      await _db.delete(_db.profiles).go();

      await _profiles.save(profile);
      for (final reading in bpReadings) {
        await _bpReadings.save(reading);
      }
      for (final reading in weightReadings) {
        await _weightReadings.save(reading);
      }
      await _reminders.ensureDefaults(profile.id);
      for (final (type, enabled) in reminderStates) {
        await _reminders.setEnabled(profile.id, type, enabled);
      }
    });
  }

  Map<String, Object?> _profileToJson(Profile p) => <String, Object?>{
        'id': p.id,
        'name': p.name,
        'birthYear': p.birthYear,
        'sex': p.sex.name,
        'heightCm': p.heightCm,
        'targetWeightKg': p.targetWeightKg,
        'targetSbp': p.targetSbp,
        'targetDbp': p.targetDbp,
        'elderMode': p.elderMode,
        'quietStart': p.quietStart,
        'quietEnd': p.quietEnd,
        'bpStandard': p.bpStandard.name,
      };

  Map<String, Object?> _bpToJson(BpReading r) => <String, Object?>{
        'id': r.id,
        'profileId': r.profileId,
        'measuredAt': r.measuredAt.toUtc().toIso8601String(),
        'systolic': r.systolic,
        'diastolic': r.diastolic,
        'pulse': r.pulse,
        'arm': r.arm,
        'posture': r.posture,
        'medicationTaken': r.medicationTaken,
        'note': r.note,
        'source': r.source.name,
        'isOutlier': r.isOutlier,
        'isBackfilled': r.isBackfilled,
      };

  Map<String, Object?> _weightToJson(WeightReading r) => <String, Object?>{
        'id': r.id,
        'profileId': r.profileId,
        'measuredAt': r.measuredAt.toUtc().toIso8601String(),
        'weightKg': r.weightKg,
        'bodyFatPct': r.bodyFatPct,
        'isFasting': r.isFasting,
        'note': r.note,
        'source': r.source.name,
      };

  Profile _profileFromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as String,
        name: j['name'] as String,
        birthYear: j['birthYear'] as int?,
        sex: Sex.fromStorage(j['sex'] as String? ?? 'unspecified'),
        heightCm: j['heightCm'] as int?,
        targetWeightKg: (j['targetWeightKg'] as num?)?.toDouble(),
        targetSbp: j['targetSbp'] as int? ?? 130,
        targetDbp: j['targetDbp'] as int? ?? 80,
        elderMode: j['elderMode'] as bool? ?? false,
        quietStart: j['quietStart'] as String?,
        quietEnd: j['quietEnd'] as String?,
        bpStandard: BpStandard.values.firstWhere(
          (standard) => standard.name == (j['bpStandard'] as String?),
          orElse: () => BpStandard.taiwanHome,
        ),
      );

  BpReading _bpFromJson(Map<String, dynamic> j) => BpReading(
        id: j['id'] as String,
        profileId: j['profileId'] as String,
        measuredAt: DateTime.parse(j['measuredAt'] as String).toUtc(),
        systolic: j['systolic'] as int,
        diastolic: j['diastolic'] as int,
        pulse: j['pulse'] as int?,
        arm: j['arm'] as String?,
        posture: j['posture'] as String?,
        medicationTaken: j['medicationTaken'] as bool?,
        note: j['note'] as String?,
        source: ReadingSource.fromStorage(j['source'] as String? ?? 'manual'),
        isOutlier: j['isOutlier'] as bool? ?? false,
        isBackfilled: j['isBackfilled'] as bool? ?? false,
      );

  WeightReading _weightFromJson(Map<String, dynamic> j) => WeightReading(
        id: j['id'] as String,
        profileId: j['profileId'] as String,
        measuredAt: DateTime.parse(j['measuredAt'] as String).toUtc(),
        weightKg: (j['weightKg'] as num).toDouble(),
        bodyFatPct: (j['bodyFatPct'] as num?)?.toDouble(),
        isFasting: j['isFasting'] as bool?,
        note: j['note'] as String?,
        source: ReadingSource.fromStorage(j['source'] as String? ?? 'manual'),
      );
}

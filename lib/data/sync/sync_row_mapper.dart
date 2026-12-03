/// 本機 payload（camelCase）與 Supabase 欄位（snake_case）互轉。
abstract final class SyncRowMapper {
  static Map<String, dynamic> toRow(
    String entityType,
    Map<String, dynamic> payload,
  ) {
    final map = <String, dynamic>{};
    for (final entry in _mappings[entityType]!.entries) {
      final value = payload[entry.key];
      if (value != null || entry.key == 'deletedAt') {
        map[entry.value] = value;
      }
    }
    return map;
  }

  static Map<String, dynamic> fromRow(
    String entityType,
    Map<String, dynamic> row,
  ) {
    final map = <String, dynamic>{};
    for (final entry in _mappings[entityType]!.entries) {
      map[entry.key] = row[entry.value];
    }
    return map;
  }

  static const Map<String, Map<String, String>> _mappings =
      <String, Map<String, String>>{
    'profile': <String, String>{
      'id': 'id',
      'name': 'name',
      'birthYear': 'birth_year',
      'sex': 'sex',
      'heightCm': 'height_cm',
      'targetWeightKg': 'target_weight_kg',
      'targetSbp': 'target_sbp',
      'targetDbp': 'target_dbp',
      'elderMode': 'elder_mode',
      'quietStart': 'quiet_start',
      'quietEnd': 'quiet_end',
      'bpStandard': 'bp_standard',
      'createdAt': 'created_at',
      'updatedAt': 'updated_at',
      'deletedAt': 'deleted_at',
    },
    'bp_reading': <String, String>{
      'id': 'id',
      'profileId': 'profile_id',
      'measuredAt': 'measured_at',
      'systolic': 'systolic',
      'diastolic': 'diastolic',
      'pulse': 'pulse',
      'arm': 'arm',
      'posture': 'posture',
      'medicationTaken': 'medication_taken',
      'note': 'note',
      'source': 'source',
      'isOutlier': 'is_outlier',
      'isBackfilled': 'is_backfilled',
      'createdAt': 'created_at',
      'updatedAt': 'updated_at',
      'deletedAt': 'deleted_at',
    },
    'weight_reading': <String, String>{
      'id': 'id',
      'profileId': 'profile_id',
      'measuredAt': 'measured_at',
      'weightKg': 'weight_kg',
      'bodyFatPct': 'body_fat_pct',
      'isFasting': 'is_fasting',
      'note': 'note',
      'source': 'source',
      'createdAt': 'created_at',
      'updatedAt': 'updated_at',
      'deletedAt': 'deleted_at',
    },
    'reminder': <String, String>{
      'id': 'id',
      'profileId': 'profile_id',
      'type': 'type',
      'timeOfDay': 'time_of_day',
      'daysOfWeek': 'days_of_week',
      'enabled': 'enabled',
      'createdAt': 'created_at',
      'updatedAt': 'updated_at',
      'deletedAt': 'deleted_at',
    },
  };
}

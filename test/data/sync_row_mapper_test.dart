import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/data/sync/sync_row_mapper.dart';

void main() {
  test('profile payload 與 Supabase 欄位互轉', () {
    final payload = <String, dynamic>{
      'id': 'p',
      'name': '王大明',
      'birthYear': 1956,
      'sex': 'male',
      'heightCm': 172,
      'targetWeightKg': null,
      'targetSbp': 130,
      'targetDbp': 80,
      'elderMode': false,
      'createdAt': '2026-12-03T00:00:00Z',
      'updatedAt': '2026-12-03T01:00:00Z',
      'deletedAt': null,
    };

    final row = SyncRowMapper.toRow('profile', payload);
    expect(row['birth_year'], 1956);
    expect(row['target_sbp'], 130);
    expect(row.containsKey('deleted_at'), isTrue);

    final back = SyncRowMapper.fromRow('profile', row);
    expect(back['birthYear'], 1956);
    expect(back['updatedAt'], '2026-12-03T01:00:00Z');
  });

  test('血壓與體重欄位映射', () {
    final bp = SyncRowMapper.toRow('bp_reading', <String, dynamic>{
      'id': 'b',
      'profileId': 'p',
      'measuredAt': '2026-12-03T00:00:00Z',
      'systolic': 132,
      'diastolic': 84,
      'isOutlier': false,
      'updatedAt': '2026-12-03T00:00:00Z',
    });
    expect(bp['profile_id'], 'p');
    expect(bp['measured_at'], '2026-12-03T00:00:00Z');
    expect(bp['is_outlier'], false);

    final weight = SyncRowMapper.toRow('weight_reading', <String, dynamic>{
      'id': 'w',
      'profileId': 'p',
      'weightKg': 68.4,
      'bodyFatPct': 22.1,
      'updatedAt': '2026-12-03T00:00:00Z',
    });
    expect(weight['weight_kg'], 68.4);
    expect(weight['body_fat_pct'], 22.1);
  });
}

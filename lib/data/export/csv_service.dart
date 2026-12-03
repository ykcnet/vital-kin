import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/entities/bp_reading.dart';
import '../../domain/entities/weight_reading.dart';
import '../../domain/repositories/bp_reading_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/weight_reading_repository.dart';

/// F-12 CSV 匯出：血壓與體重合併成一個 Excel 可讀檔（UTF-8 BOM）。
class CsvService {
  CsvService(this._profiles, this._bpReadings, this._weightReadings);

  final ProfileRepository _profiles;
  final BpReadingRepository _bpReadings;
  final WeightReadingRepository _weightReadings;

  Future<File> export({Directory? directory}) async {
    final profile = await _profiles.get();
    if (profile == null) throw StateError('尚未建立個人資料');

    final bp = await _bpReadings.listForProfile(profile.id);
    final weights = await _weightReadings.listForProfile(profile.id);
    final rows = <_CsvRow>[
      for (final reading in bp)
        _CsvRow(time: reading.measuredAt, bp: reading),
      for (final reading in weights)
        _CsvRow(time: reading.measuredAt, weight: reading),
    ]..sort((a, b) => a.time.compareTo(b.time));

    final buffer = StringBuffer()
      ..writeln('類型,日期時間,收縮壓,舒張壓,脈搏,體重kg,體脂%,備註');
    for (final row in rows) {
      final bpReading = row.bp;
      final weightReading = row.weight;
      buffer.writeln(
        <String>[
          bpReading == null ? '體重' : '血壓',
          _formatTime(row.time),
          bpReading?.systolic.toString() ?? '',
          bpReading?.diastolic.toString() ?? '',
          bpReading?.pulse?.toString() ?? '',
          weightReading?.weightKg.toStringAsFixed(1) ?? '',
          weightReading?.bodyFatPct?.toStringAsFixed(1) ?? '',
          _escape(bpReading?.note ?? weightReading?.note ?? ''),
        ].join(','),
      );
    }

    final targetDirectory = directory ?? await getTemporaryDirectory();
    final now = DateTime.now();
    final file = File(
      '${targetDirectory.path}/vital_kin_export_'
      '${now.year}${_two(now.month)}${_two(now.day)}.csv',
    );
    await file.writeAsBytes(
      <int>[0xEF, 0xBB, 0xBF, ...utf8.encode(buffer.toString())],
      flush: true,
    );
    return file;
  }

  String _formatTime(DateTime utc) {
    final local = utc.toLocal();
    return '${local.year}-${_two(local.month)}-${_two(local.day)} '
        '${_two(local.hour)}:${_two(local.minute)}';
  }

  String _escape(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  String _two(int value) => value.toString().padLeft(2, '0');
}

class _CsvRow {
  const _CsvRow({required this.time, this.bp, this.weight});

  final DateTime time;
  final BpReading? bp;
  final WeightReading? weight;
}

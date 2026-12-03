import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/profile.dart';
import '../../domain/repositories/bp_reading_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/weight_reading_repository.dart';
import '../../domain/rules/age.dart';
import '../../domain/rules/bmi.dart';
import '../../domain/rules/bp_summary.dart';
import '../../domain/rules/trend_series.dart';
import '../../domain/rules/weight_summary.dart';

/// F-09：A4 一頁 PDF 報告（基本資料、30 天摘要、趨勢圖、免責聲明）。
class ReportService {
  ReportService(this._profiles, this._bpReadings, this._weightReadings);

  final ProfileRepository _profiles;
  final BpReadingRepository _bpReadings;
  final WeightReadingRepository _weightReadings;

  Future<File> generate({Directory? directory}) async {
    final profile = await _profiles.get();
    if (profile == null) throw StateError('尚未建立個人資料');

    final now = DateTime.now();
    final bp = await _bpReadings.listForProfile(profile.id);
    final weights = await _weightReadings.listForProfile(profile.id);
    final bpPoints = bpTrendPoints(
      bp,
      window: TrendWindow.days30,
      today: now,
    );
    final weightPoints = weightTrendPoints(
      weights,
      window: TrendWindow.days30,
      today: now,
    );
    final bpSummary = summarizeBp(
      bpPoints.map((p) => p.reading),
      targetSbp: profile.targetSbp,
      targetDbp: profile.targetDbp,
    );
    final weightSummary =
        summarizeWeight(weightPoints.map((p) => p.reading));

    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansTC-Regular.ttf'),
    );
    final doc = pw.Document();
    const sectionStyle = pw.TextStyle(
      fontSize: 13,
      fontWeight: pw.FontWeight.bold,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(base: font, bold: font),
        build: (context) => <pw.Widget>[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text(
                'VitalKin 健康報告',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                _formatDate(now),
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
          ),
          pw.Divider(),
          pw.SizedBox(height: 8),
          pw.Text('基本資料', style: sectionStyle),
          pw.SizedBox(height: 4),
          _row('姓名', profile.name),
          _row('年齡', _ageLabel(profile, now)),
          _row('性別', profile.sex.label),
          _row('身高', profile.heightCm == null ? '未設定' : '${profile.heightCm} cm'),
          _row('BMI', _bmiLabel(profile, weightPoints)),
          _row(
            '目標血壓',
            '${profile.targetSbp}/${profile.targetDbp} mmHg',
          ),
          pw.SizedBox(height: 10),
          pw.Text('近 30 天摘要', style: sectionStyle),
          pw.SizedBox(height: 4),
          if (bpSummary == null)
            pw.Text('此期間沒有血壓紀錄', style: const pw.TextStyle(fontSize: 10))
          else ...<pw.Widget>[
            _row(
              '血壓平均',
              '${bpSummary.averageSystolic.round()}/'
                  '${bpSummary.averageDiastolic.round()} mmHg'
                  '（${bpSummary.count} 筆）',
            ),
            _row(
              '血壓最高／最低',
              '${bpSummary.highestSystolic}/${bpSummary.highestDiastolic}'
                  ' ／ '
                  '${bpSummary.lowestSystolic}/${bpSummary.lowestDiastolic}',
            ),
            _row(
              '達標率',
              '${bpSummary.achievementRatePct.round()}%',
            ),
          ],
          if (weightSummary != null)
            _row(
              '體重',
              '平均 ${weightSummary.averageKg.toStringAsFixed(1)}／'
                  '最高 ${weightSummary.highestKg.toStringAsFixed(1)}／'
                  '最低 ${weightSummary.lowestKg.toStringAsFixed(1)} kg'
                  '（${weightSummary.count} 筆）',
            ),
          pw.SizedBox(height: 10),
          pw.Text('血壓趨勢（近 30 天）', style: sectionStyle),
          pw.SizedBox(height: 4),
          if (bpPoints.length < 2)
            pw.Text('資料不足，無法繪圖', style: const pw.TextStyle(fontSize: 10))
          else
            pw.SizedBox(
              height: 130,
              child: _bpChart(bpPoints, profile),
            ),
          pw.SizedBox(height: 10),
          pw.Text('體重趨勢（近 30 天）', style: sectionStyle),
          pw.SizedBox(height: 4),
          if (weightPoints.length < 2)
            pw.Text('資料不足，無法繪圖', style: const pw.TextStyle(fontSize: 10))
          else
            pw.SizedBox(
              height: 130,
              child: _weightChart(weightPoints),
            ),
          pw.SizedBox(height: 12),
          pw.Divider(),
          pw.Text(
            '本報告僅供個人健康紀錄與趨勢參考，不具醫療診斷功能，'
            '亦不能取代專業醫療建議。分級、統計與圖表僅為參考資訊。',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ],
      ),
    );

    final targetDirectory = directory ?? await getTemporaryDirectory();
    final file = File(
      '${targetDirectory.path}/vital_kin_report_'
      '${now.year}${_two(now.month)}${_two(now.day)}.pdf',
    );
    await file.writeAsBytes(await doc.save(), flush: true);
    return file;
  }

  pw.Widget _row(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.SizedBox(width: 110, child: pw.Text(label)),
          pw.Expanded(child: pw.Text(value)),
        ],
      ),
    );
  }

  pw.Widget _bpChart(List<BpTrendPoint> points, Profile profile) {
    final values = <int>[
      for (final p in points) p.reading.systolic,
      for (final p in points) p.reading.diastolic,
      profile.targetSbp,
      profile.targetDbp,
    ];
    final minY = ((values.reduce((a, b) => a < b ? a : b)) / 20).floor() * 20;
    final maxY = ((values.reduce((a, b) => a > b ? a : b)) / 20).ceil() * 20;
    final ticks = <int>[
      for (var y = minY; y <= maxY; y += 20) y,
    ];
    final start = trendWindowStart(
      window: TrendWindow.days30,
      today: DateTime.now(),
    );

    return pw.Chart(
      grid: pw.CartesianGrid(
        xAxis: pw.FixedAxis<int>(
          const <int>[0, 7, 14, 21, 29],
          format: (value) {
            final date = start.add(Duration(days: value.toInt()));
            return '${date.month}/${date.day}';
          },
          textStyle: const pw.TextStyle(fontSize: 7),
        ),
        yAxis: pw.FixedAxis<int>(
          ticks,
          textStyle: const pw.TextStyle(fontSize: 7),
        ),
      ),
      datasets: <pw.Dataset>[
        pw.LineDataSet<pw.PointChartValue>(
          data: <pw.PointChartValue>[
            for (final p in points)
              pw.PointChartValue(p.day, p.reading.systolic.toDouble()),
          ],
          color: PdfColors.red700,
          drawPoints: false,
          legend: '收縮壓',
        ),
        pw.LineDataSet<pw.PointChartValue>(
          data: <pw.PointChartValue>[
            for (final p in points)
              pw.PointChartValue(p.day, p.reading.diastolic.toDouble()),
          ],
          color: PdfColors.blue700,
          drawPoints: false,
          legend: '舒張壓',
        ),
      ],
    );
  }

  pw.Widget _weightChart(List<WeightTrendPoint> points) {
    final values = <double>[
      for (final p in points) p.reading.weightKg,
    ];
    final minY = values.reduce((a, b) => a < b ? a : b).floorToDouble() - 1;
    final maxY = values.reduce((a, b) => a > b ? a : b).ceilToDouble() + 1;
    final step = ((maxY - minY) / 4).ceilToDouble().clamp(1, 10);
    final ticks = <double>[
      for (var y = minY; y <= maxY + 0.001; y += step) y,
    ];
    final start = trendWindowStart(
      window: TrendWindow.days30,
      today: DateTime.now(),
    );

    return pw.Chart(
      grid: pw.CartesianGrid(
        xAxis: pw.FixedAxis<int>(
          const <int>[0, 7, 14, 21, 29],
          format: (value) {
            final date = start.add(Duration(days: value.toInt()));
            return '${date.month}/${date.day}';
          },
          textStyle: const pw.TextStyle(fontSize: 7),
        ),
        yAxis: pw.FixedAxis<double>(
          ticks,
          format: (value) => value.toStringAsFixed(0),
          textStyle: const pw.TextStyle(fontSize: 7),
        ),
      ),
      datasets: <pw.Dataset>[
        pw.LineDataSet<pw.PointChartValue>(
          data: <pw.PointChartValue>[
            for (final p in points)
              pw.PointChartValue(p.day, p.reading.weightKg),
          ],
          color: PdfColors.teal700,
          drawPoints: false,
          legend: '體重',
        ),
      ],
    );
  }

  String _ageLabel(Profile profile, DateTime now) {
    final age = profile.ageAt(now);
    if (age == null) return '未設定';
    return '約 $age 歲（民國 ${profile.birthYear! - rocEpochYear} 年生）';
  }

  String _bmiLabel(Profile profile, List<WeightTrendPoint> points) {
    if (profile.heightCm == null || points.isEmpty) return '資料不足';
    final bmiValue = bmi(
      weightKg: points.last.reading.weightKg,
      heightCm: profile.heightCm!,
    );
    return '${bmiValue.toStringAsFixed(1)}（${bmiCategory(bmiValue).label}）';
  }

  String _formatDate(DateTime date) {
    return '${date.year}/${_two(date.month)}/${_two(date.day)} '
        '${_two(date.hour)}:${_two(date.minute)}';
  }

  String _two(int value) => value.toString().padLeft(2, '0');
}

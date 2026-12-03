import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/entities/profile.dart';
import '../../domain/rules/bp_summary.dart';
import '../../domain/rules/insights.dart';
import '../../domain/rules/measurement_week.dart';
import '../../domain/rules/trend_series.dart';
import '../../domain/rules/weight_summary.dart';
import '../blood_pressure/providers/bp_providers.dart';
import '../profile/providers/profile_providers.dart';
import '../weight/providers/weight_providers.dart';

/// F-05 趨勢圖：血壓雙線＋目標線、體重曲線＋7 日移動平均，區間 7/30/90 天。
class TrendsPage extends ConsumerWidget {
  const TrendsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('分析')),
        body: const Center(child: Text('先建立我的資料')),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('分析 · ${profile.name}'),
          bottom: const TabBar(
            tabs: <Widget>[
              Tab(text: '血壓'),
              Tab(text: '體重'),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _BpTrend(profile: profile),
            _WeightTrend(profile: profile),
          ],
        ),
      ),
    );
  }
}

class _BpTrend extends ConsumerStatefulWidget {
  const _BpTrend({required this.profile});

  final Profile profile;

  @override
  ConsumerState<_BpTrend> createState() => _BpTrendState();
}

class _BpTrendState extends ConsumerState<_BpTrend> {
  TrendWindow _window = TrendWindow.days7;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(bpReadingsProvider(widget.profile.id));

    return Column(
      children: <Widget>[
        _WindowSelector(
          value: _window,
          onChanged: (window) => setState(() => _window = window),
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('載入失敗：$e')),
            data: (readings) {
              final points = bpTrendPoints(
                readings,
                window: _window,
                today: DateTime.now(),
              );
              if (points.isEmpty) {
                return _EmptyChart(
                  message: '${_window.label}內還沒有血壓紀錄',
                  actionLabel: '記錄血壓',
                  onAction: () => context.push('/bp/new'),
                );
              }
              final summary = summarizeBp(
                points.map((p) => p.reading),
                targetSbp: widget.profile.targetSbp,
                targetDbp: widget.profile.targetDbp,
              );
              return ListView(
                children: <Widget>[
                  SizedBox(
                    height: 320,
                    child: _BpChart(
                      points: points,
                      profile: widget.profile,
                      window: _window,
                    ),
                  ),
                  if (summary != null)
                    _BpSummaryCard(summary: summary, window: _window),
                  _WeightBpInsightCard(profileId: widget.profile.id),
                  _MeasurementWeekCard(profileId: widget.profile.id),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WeightTrend extends ConsumerStatefulWidget {
  const _WeightTrend({required this.profile});

  final Profile profile;

  @override
  ConsumerState<_WeightTrend> createState() => _WeightTrendState();
}

class _WeightTrendState extends ConsumerState<_WeightTrend> {
  TrendWindow _window = TrendWindow.days7;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(weightReadingsProvider(widget.profile.id));

    return Column(
      children: <Widget>[
        _WindowSelector(
          value: _window,
          onChanged: (window) => setState(() => _window = window),
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('載入失敗：$e')),
            data: (readings) {
              final points = weightTrendPoints(
                readings,
                window: _window,
                today: DateTime.now(),
              );
              if (points.isEmpty) {
                return _EmptyChart(
                  message: '${_window.label}內還沒有體重紀錄',
                  actionLabel: '記錄體重',
                  onAction: () => context.push('/weight/new'),
                );
              }
              final summary =
                  summarizeWeight(points.map((p) => p.reading));
              return ListView(
                children: <Widget>[
                  SizedBox(
                    height: 320,
                    child: _WeightChart(points: points, window: _window),
                  ),
                  if (summary != null)
                    _WeightSummaryCard(summary: summary, window: _window),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WindowSelector extends StatelessWidget {
  const _WindowSelector({required this.value, required this.onChanged});

  final TrendWindow value;
  final ValueChanged<TrendWindow> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SegmentedButton<TrendWindow>(
        segments: <ButtonSegment<TrendWindow>>[
          for (final window in TrendWindow.values)
            ButtonSegment<TrendWindow>(
              value: window,
              label: Text(window.label),
            ),
        ],
        selected: <TrendWindow>{value},
        showSelectedIcon: false,
        expandedInsets: EdgeInsets.zero,
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
    );
  }
}

class _BpChart extends StatelessWidget {
  const _BpChart({
    required this.points,
    required this.profile,
    required this.window,
  });

  final List<BpTrendPoint> points;
  final Profile profile;
  final TrendWindow window;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final start = trendWindowStart(window: window, today: DateTime.now());
    final values = <double>[
      for (final p in points) p.reading.systolic.toDouble(),
      for (final p in points) p.reading.diastolic.toDouble(),
      profile.targetSbp.toDouble(),
      profile.targetDbp.toDouble(),
    ];
    final bounds = _bounds(values, step: 20, padding: 10);

    return _ChartFrame(
      legend: <Widget>[
        _LegendEntry(color: colors.primary, label: '收縮壓'),
        _LegendEntry(color: colors.tertiary, label: '舒張壓'),
        _LegendEntry(
          color: colors.outline,
          label: '目標 ${profile.targetSbp}/${profile.targetDbp}',
        ),
      ],
      child: LineChart(
        key: const Key('bp-trend-chart'),
        LineChartData(
          minX: 0,
          maxX: window.days.toDouble(),
          minY: bounds.min,
          maxY: bounds.max,
          clipData: const FlClipData.all(),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: 20,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colors.outlineVariant,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval: 20,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    value.toInt().toString(),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: _labelInterval(window),
                getTitlesWidget: (value, meta) => _dayLabel(
                  context,
                  value,
                  meta,
                  start,
                  window,
                ),
              ),
            ),
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: <HorizontalLine>[
              _targetLine(profile.targetSbp.toDouble(), colors.outline),
              _targetLine(profile.targetDbp.toDouble(), colors.outline),
            ],
          ),
          lineBarsData: <LineChartBarData>[
            _line(
              <FlSpot>[
                for (final p in points)
                  FlSpot(p.day, p.reading.systolic.toDouble()),
              ],
              colors.primary,
            ),
            _line(
              <FlSpot>[
                for (final p in points)
                  FlSpot(p.day, p.reading.diastolic.toDouble()),
              ],
              colors.tertiary,
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => colors.inverseSurface,
              getTooltipItems: (spots) => <LineTooltipItem?>[
                for (final spot in spots)
                  LineTooltipItem(
                    spot.barIndex == 0
                        ? '${_timeLabel(points[spot.spotIndex].reading.measuredAt)}'
                              ' · 收縮 ${spot.y.toInt()}'
                        : '舒張 ${spot.y.toInt()}',
                    TextStyle(color: colors.onInverseSurface),
                  ),
              ],
            ),
          ),
        ),
        transformationConfig: const FlTransformationConfig(
          scaleAxis: FlScaleAxis.horizontal,
          minScale: 1,
          maxScale: 5,
        ),
      ),
    );
  }

  LineChartBarData _line(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      color: color,
      barWidth: 2,
      isCurved: false,
      dotData: FlDotData(show: spots.length <= 31),
    );
  }

  HorizontalLine _targetLine(double y, Color color) {
    return HorizontalLine(
      y: y,
      color: color,
      strokeWidth: 1,
      dashArray: <int>[6, 4],
    );
  }
}

class _BpSummaryCard extends StatelessWidget {
  const _BpSummaryCard({required this.summary, required this.window});

  final BpSummary summary;
  final TrendWindow window;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '摘要 · ${window.label}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              _SummaryRow(
                label: '平均',
                value: '${summary.averageSystolic.round()} / '
                    '${summary.averageDiastolic.round()} mmHg',
              ),
              _SummaryRow(
                label: '最高',
                value: '${summary.highestSystolic} / '
                    '${summary.highestDiastolic} mmHg',
              ),
              _SummaryRow(
                label: '最低',
                value: '${summary.lowestSystolic} / '
                    '${summary.lowestDiastolic} mmHg',
              ),
              _SummaryRow(
                label: '達標率',
                value: '${summary.achievementRatePct.round()}%'
                    '（${summary.count} 筆）',
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '分級與達標為參考值，非診斷',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          SizedBox(width: 72, child: Text(label)),
          Expanded(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}

class _WeightChart extends StatelessWidget {
  const _WeightChart({required this.points, required this.window});

  final List<WeightTrendPoint> points;
  final TrendWindow window;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final start = trendWindowStart(window: window, today: DateTime.now());
    final bounds = _bounds(
      <double>[
        for (final p in points) p.reading.weightKg,
        for (final p in points) p.movingAverageKg,
      ],
      step: 1,
      padding: 2,
    );

    return _ChartFrame(
      legend: <Widget>[
        _LegendEntry(color: colors.primary, label: '體重'),
        _LegendEntry(color: colors.secondary, label: '7 日移動平均'),
      ],
      child: LineChart(
        key: const Key('weight-trend-chart'),
        LineChartData(
          minX: 0,
          maxX: window.days.toDouble(),
          minY: bounds.min,
          maxY: bounds.max,
          clipData: const FlClipData.all(),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval:
                ((bounds.max - bounds.min) / 5).clamp(1, 20).toDouble(),
            getDrawingHorizontalLine: (_) => FlLine(
              color: colors.outlineVariant,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval:
                    ((bounds.max - bounds.min) / 5).clamp(1, 20).toDouble(),
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    value.toStringAsFixed(1),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: _labelInterval(window),
                getTitlesWidget: (value, meta) => _dayLabel(
                  context,
                  value,
                  meta,
                  start,
                  window,
                ),
              ),
            ),
          ),
          lineBarsData: <LineChartBarData>[
            _line(
              <FlSpot>[
                for (final p in points) FlSpot(p.day, p.reading.weightKg),
              ],
              colors.primary,
              showDots: points.length <= 31,
            ),
            LineChartBarData(
              spots: <FlSpot>[
                for (final p in points) FlSpot(p.day, p.movingAverageKg),
              ],
              color: colors.secondary,
              barWidth: 2,
              isCurved: false,
              dashArray: <int>[6, 4],
              dotData: const FlDotData(show: false),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => colors.inverseSurface,
              getTooltipItems: (spots) => <LineTooltipItem?>[
                for (final spot in spots)
                  LineTooltipItem(
                    spot.barIndex == 0
                        ? '${_timeLabel(points[spot.spotIndex].reading.measuredAt)}'
                              ' · ${spot.y.toStringAsFixed(1)} kg'
                        : '7 日均 ${spot.y.toStringAsFixed(1)} kg',
                    TextStyle(color: colors.onInverseSurface),
                  ),
              ],
            ),
          ),
        ),
        transformationConfig: const FlTransformationConfig(
          scaleAxis: FlScaleAxis.horizontal,
          minScale: 1,
          maxScale: 5,
        ),
      ),
    );
  }

  LineChartBarData _line(
    List<FlSpot> spots,
    Color color, {
    required bool showDots,
  }) {
    return LineChartBarData(
      spots: spots,
      color: color,
      barWidth: 2,
      isCurved: false,
      dotData: FlDotData(show: showDots),
    );
  }
}

class _WeightSummaryCard extends StatelessWidget {
  const _WeightSummaryCard({required this.summary, required this.window});

  final WeightSummary summary;
  final TrendWindow window;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '摘要 · ${window.label}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              _SummaryRow(
                label: '平均',
                value: '${summary.averageKg.toStringAsFixed(1)} kg',
              ),
              _SummaryRow(
                label: '最高',
                value: '${summary.highestKg.toStringAsFixed(1)} kg',
              ),
              _SummaryRow(
                label: '最低',
                value: '${summary.lowestKg.toStringAsFixed(1)} kg',
              ),
              _SummaryRow(label: '筆數', value: '${summary.count} 筆'),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeightBpInsightCard extends ConsumerWidget {
  const _WeightBpInsightCard({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bp = ref.watch(bpReadingsProvider(profileId)).value;
    final weight = ref.watch(weightReadingsProvider(profileId)).value;
    if (bp == null || weight == null) return const SizedBox.shrink();

    final insight = analyzeWeightBp(
      bpReadings: bp,
      weightReadings: weight,
      today: DateTime.now(),
    );
    if (insight == null) return const SizedBox.shrink();

    final rising = insight.slopeMmHgPerKg > 0;
    final text = rising
        ? '體重每增加 1 kg，收縮壓平均上升 '
            '${insight.slopeMmHgPerKg.toStringAsFixed(1)} mmHg'
        : '體重每減少 1 kg，收縮壓平均下降 '
            '${insight.slopeMmHgPerKg.abs().toStringAsFixed(1)} mmHg';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '觀察 · 體重與收縮壓',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(text),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'r = ${insight.correlation.toStringAsFixed(2)}、'
                '${insight.sampleDays} 天；觀察到關聯，非因果。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeasurementWeekCard extends ConsumerWidget {
  const _MeasurementWeekCard({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readings = ref.watch(bpReadingsProvider(profileId)).value;
    if (readings == null) return const SizedBox.shrink();

    final progress = sevenDayMeasurementProgress(
      readings,
      today: DateTime.now(),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '722 量測週',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(value: progress.ratio),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${progress.completedDays}/${progress.totalDays} 天完成'
                '（每天早、晚各 2 次）',
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '連續 7 天的早晚量測，可讓平均值更可靠。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 圖表外框：圖例、圖表本體、縮放提示。
class _ChartFrame extends StatelessWidget {
  const _ChartFrame({required this.legend, required this.child});

  final List<Widget> legend;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: legend,
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(child: child),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '雙指縮放、拖動可查看細節；點一下資料點看數值',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 16,
          height: 3,
          color: color,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _EmptyChart extends StatelessWidget {
  const _EmptyChart({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.show_chart, size: 56),
            const SizedBox(height: AppSpacing.md),
            Text(message, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            const Text('記錄後就會出現趨勢'),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}

double _labelInterval(TrendWindow window) {
  if (window.days <= 7) return 1;
  if (window.days <= 30) return 7;
  return 15;
}

Widget _dayLabel(
  BuildContext context,
  double value,
  TitleMeta meta,
  DateTime start,
  TrendWindow window,
) {
  if (value < 0 || value > window.days - 1) {
    return const SizedBox.shrink();
  }
  final date = start.add(Duration(days: value.round()));
  return SideTitleWidget(
    meta: meta,
    space: 6,
    child: Text(
      '${date.month}/${date.day}',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

String _timeLabel(DateTime utc) {
  final local = utc.toLocal();
  return '${local.month}/${local.day} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

({double min, double max}) _bounds(
  List<double> values, {
  required double step,
  required double padding,
}) {
  var lower = values.reduce((a, b) => a < b ? a : b) - padding;
  var upper = values.reduce((a, b) => a > b ? a : b) + padding;
  lower = (lower / step).floor() * step;
  upper = (upper / step).ceil() * step;
  if (lower < 0) lower = 0;
  return (min: lower, max: upper);
}

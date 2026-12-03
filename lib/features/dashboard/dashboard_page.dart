import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/entities/bp_reading.dart';
import '../../domain/rules/blood_pressure.dart';
import '../blood_pressure/providers/bp_providers.dart';
import '../weight/providers/weight_providers.dart';
import '../profile/providers/profile_providers.dart';
import '../settings/providers/reminder_providers.dart';
import '../settings/providers/sync_providers.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfile = ref.watch(myProfileProvider);
    final profile = asyncProfile.value;
    ref.watch(autoSyncProvider);
    if (profile != null) {
      ref.watch(reminderSyncProvider(profile.id));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(profile?.name ?? 'VitalKin'),
        titleSpacing: 16,
      ),
      body: asyncProfile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('載入失敗：$e')),
        data: (profile) {
          if (profile == null) {
            return _EmptyState(
              onCreate: () => context.push('/profile'),
            );
          }
          if (profile.elderMode) {
            return const _ElderHome();
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: const <Widget>[
              _BpCard(),
              SizedBox(height: AppSpacing.md),
              _WeightCard(),
            ],
          );
        },
      ),
    );
  }
}

class _BpCard extends ConsumerWidget {
  const _BpCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncLatest = ref.watch(latestBpProvider);
    final standard =
        ref.watch(currentProfileProvider)?.bpStandard ??
            BpStandard.taiwanHome;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('今天血壓'),
            const SizedBox(height: AppSpacing.sm),
            asyncLatest.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('讀取失敗：$e'),
              data: (reading) => reading == null
                  ? const Text('今天還沒量')
                  : _ReadingSummary(reading: reading, standard: standard),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: () => context.push('/bp/new'),
              icon: const Icon(Icons.add),
              label: const Text('記錄血壓'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingSummary extends StatelessWidget {  const _ReadingSummary({required this.reading, required this.standard});

  final BpReading reading;
  final BpStandard standard;

  @override
  Widget build(BuildContext context) {
    final local = reading.measuredAt.toLocal();
    final level = classifyBp(
      systolic: reading.systolic,
      diastolic: reading.diastolic,
      standard: standard,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '${reading.systolic} / ${reading.diastolic}'
          '${reading.pulse == null ? '' : ' · 脈搏 ${reading.pulse}'}',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${local.month}/${local.day} '
          '${local.hour.toString().padLeft(2, '0')}:'
          '${local.minute.toString().padLeft(2, '0')} · ${level.label}（參考值，非診斷）',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _WeightCard extends ConsumerWidget {
  const _WeightCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncLatest = ref.watch(latestWeightProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('最新體重'),
            const SizedBox(height: AppSpacing.sm),
            asyncLatest.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('讀取失敗：$e'),
              data: (reading) => reading == null
                  ? const Text('尚未記錄')
                  : Text(
                      '${reading.weightKg.toStringAsFixed(1)} kg'
                      '${reading.bodyFatPct == null ? '' : ' · 體脂 ${reading.bodyFatPct!.toStringAsFixed(1)}%'}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => context.push('/weight/new'),
              icon: const Icon(Icons.add),
              label: const Text('記錄體重'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ElderHome extends ConsumerWidget {
  const _ElderHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncLatest = ref.watch(latestBpProvider);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              '今天量了嗎？',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            asyncLatest.when(
              loading: () => const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(),
              ),
              error: (e, _) => Text('讀取失敗：$e'),
              data: (reading) => Text(
                reading == null
                    ? '今天還沒量'
                    : _elderReadingLabel(reading),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              height: 96,
              child: FilledButton.icon(
                onPressed: () => context.push('/bp/new'),
                icon: const Icon(Icons.add, size: 40),
                label: const Text(
                  '記錄血壓',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _elderReadingLabel(BpReading reading) {
    final local = reading.measuredAt.toLocal();
    return '${local.month}/${local.day} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')} · '
        '${reading.systolic}/${reading.diastolic}';
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.group_add_outlined, size: 56),
            const SizedBox(height: AppSpacing.md),
            Text(
              '還沒有個人資料',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text('先建立自己的資料，之後記錄血壓與體重'),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onCreate, child: const Text('建立我的資料')),
          ],
        ),
      ),
    );
  }
}

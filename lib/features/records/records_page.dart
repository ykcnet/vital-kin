import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/entities/bp_reading.dart';
import '../../domain/entities/weight_reading.dart';
import '../../domain/rules/blood_pressure.dart';
import '../blood_pressure/providers/bp_providers.dart';
import '../profile/providers/profile_providers.dart';
import '../weight/providers/weight_providers.dart';

class RecordsPage extends ConsumerWidget {
  const RecordsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('紀錄')),
        body: const Center(child: Text('先建立我的資料')),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('紀錄 · ${profile.name}'),
          bottom: const TabBar(
            tabs: <Widget>[
              Tab(text: '血壓'),
              Tab(text: '體重'),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _BpList(profileId: profile.id, standard: profile.bpStandard),
            _WeightList(profileId: profile.id),
          ],
        ),
      ),
    );
  }
}

class _BpList extends ConsumerWidget {
  const _BpList({required this.profileId, required this.standard});

  final String profileId;
  final BpStandard standard;

  Future<void> _delete(BuildContext context, WidgetRef ref, BpReading r) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('刪除這筆血壓？'),
        content: const Text('刪除後將不再顯示於紀錄與趨勢。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('刪除'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(bpReadingRepositoryProvider).delete(r.id);
      ref.invalidate(bpReadingsProvider(profileId));
      ref.invalidate(latestBpProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(bpReadingsProvider(profileId));

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('載入失敗：$e')),
      data: (readings) {
        if (readings.isEmpty) {
          return const Center(child: Text('還沒有血壓紀錄'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: readings.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final r = readings[index];
            final local = r.measuredAt.toLocal();
            final level = classifyBp(
              systolic: r.systolic,
              diastolic: r.diastolic,
              standard: standard,
            );
            return Card(
              child: ListTile(
                title: Text(
                  '${r.systolic} / ${r.diastolic}'
                  '${r.pulse == null ? '' : ' · 脈搏 ${r.pulse}'}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(
                  '${local.month}/${local.day} '
                  '${local.hour.toString().padLeft(2, '0')}:'
                  '${local.minute.toString().padLeft(2, '0')} · ${level.label}'
                  '${r.isOutlier ? ' · 超出合理範圍' : ''}',
                ),
                onTap: () => context.push('/bp/new', extra: r),
                trailing: IconButton(
                  onPressed: () => _delete(context, ref, r),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: '刪除',
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _WeightList extends ConsumerWidget {
  const _WeightList({required this.profileId});

  final String profileId;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    WeightReading r,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('刪除這筆體重？'),
        content: const Text('刪除後將不再顯示於紀錄與趨勢。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('刪除'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(weightReadingRepositoryProvider).delete(r.id);
      ref.invalidate(weightReadingsProvider(profileId));
      ref.invalidate(latestWeightProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(weightReadingsProvider(profileId));

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('載入失敗：$e')),
      data: (readings) {
        if (readings.isEmpty) {
          return const Center(child: Text('還沒有體重紀錄'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: readings.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final r = readings[index];
            final local = r.measuredAt.toLocal();
            return Card(
              child: ListTile(
                title: Text(
                  '${r.weightKg.toStringAsFixed(1)} kg',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(
                  '${local.month}/${local.day} '
                  '${local.hour.toString().padLeft(2, '0')}:'
                  '${local.minute.toString().padLeft(2, '0')}'
                  '${r.bodyFatPct == null ? '' : ' · 體脂 ${r.bodyFatPct!.toStringAsFixed(1)}%'}',
                ),
                onTap: () => context.push('/weight/new', extra: r),
                trailing: IconButton(
                  onPressed: () => _delete(context, ref, r),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: '刪除',
                ),
              ),
            );
          },
        );
      },
    );
  }
}

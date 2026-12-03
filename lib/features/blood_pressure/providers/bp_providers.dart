import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../data/repositories/drift_bp_reading_repository.dart';
import '../../../domain/entities/bp_reading.dart';
import '../../../domain/repositories/bp_reading_repository.dart';
import '../../profile/providers/profile_providers.dart';

final Provider<BpReadingRepository> bpReadingRepositoryProvider =
    Provider<BpReadingRepository>(
  (ref) => DriftBpReadingRepository(ref.watch(appDatabaseProvider)),
);

/// 我的最近一筆血壓。
final FutureProvider<BpReading?> latestBpProvider =
    FutureProvider<BpReading?>((ref) {
  final profile = ref.watch(currentProfileProvider);
  if (profile == null) return Future<BpReading?>.value(null);
  return ref.watch(bpReadingRepositoryProvider).latestForProfile(profile.id);
});

/// 指定使用者的血壓紀錄（趨勢頁用）。
final bpReadingsProvider = FutureProvider.family<List<BpReading>, String>((
  ref,
  profileId,
) {
  return ref.watch(bpReadingRepositoryProvider).listForProfile(profileId);
});

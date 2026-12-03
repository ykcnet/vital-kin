import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../data/repositories/drift_weight_reading_repository.dart';
import '../../../domain/entities/weight_reading.dart';
import '../../../domain/repositories/weight_reading_repository.dart';
import '../../profile/providers/profile_providers.dart';

final Provider<WeightReadingRepository> weightReadingRepositoryProvider =
    Provider<WeightReadingRepository>(
  (ref) => DriftWeightReadingRepository(ref.watch(appDatabaseProvider)),
);

final FutureProvider<WeightReading?> latestWeightProvider =
    FutureProvider<WeightReading?>((ref) {
  final profile = ref.watch(currentProfileProvider);
  if (profile == null) return Future<WeightReading?>.value(null);
  return ref.watch(weightReadingRepositoryProvider).latestForProfile(profile.id);
});

final weightReadingsProvider =
    FutureProvider.family<List<WeightReading>, String>((ref, profileId) {
  return ref.watch(weightReadingRepositoryProvider).listForProfile(profileId);
});

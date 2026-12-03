import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../data/repositories/drift_profile_repository.dart';
import '../../../domain/entities/profile.dart';
import '../../../domain/repositories/profile_repository.dart';

final Provider<ProfileRepository> profileRepositoryProvider =
    Provider<ProfileRepository>(
  (ref) => DriftProfileRepository(ref.watch(appDatabaseProvider)),
);

/// 本機唯一的使用者資料；尚未建立時為 null。
final AsyncNotifierProvider<MyProfileNotifier, Profile?> myProfileProvider =
    AsyncNotifierProvider<MyProfileNotifier, Profile?>(MyProfileNotifier.new);

class MyProfileNotifier extends AsyncNotifier<Profile?> {
  @override
  Future<Profile?> build() => ref.watch(profileRepositoryProvider).get();

  Future<void> save(Profile profile) async {
    await ref.read(profileRepositoryProvider).save(profile);
    state = AsyncData(await ref.read(profileRepositoryProvider).get());
  }
}

/// 同步取值，供輸入頁與各項 provider 直接使用。
final Provider<Profile?> currentProfileProvider = Provider<Profile?>((ref) {
  return ref.watch(myProfileProvider).value;
});

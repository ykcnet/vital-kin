import '../entities/profile.dart';

/// 本機使用者的資料存取介面（純 Dart）。實作在 `data/repositories`。
///
/// P1 採單人模型：一台裝置只保留一位使用者；多帳號與家人資料見 F-15。
abstract interface class ProfileRepository {
  /// 本機唯一的使用者資料；尚未建立時為 null。
  Future<Profile?> get();

  /// 新增或更新（以 id 判斷）。
  Future<void> save(Profile profile);
}

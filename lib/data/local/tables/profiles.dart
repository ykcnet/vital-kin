import 'package:drift/drift.dart';

/// 本機使用者（規劃文件 §5.1 PROFILE）。
///
/// `project-plan §5.2`：`profile_id` 從第一版就存在；`account_id` 決定擁有者、
/// `family_id` 決定共享範圍；本機階段兩者允許為空，Phase 3 同步時補齊。
@DataClassName('ProfileRow')
@TableIndex(name: 'idx_profiles_account', columns: {#accountId})
class Profiles extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().nullable()();
  TextColumn get familyId => text().nullable()();

  TextColumn get name => text().withLength(min: 1, max: 50)();

  /// 只存西元出生年（個資最小化），年齡由程式換算。
  IntColumn get birthYear => integer().nullable()();
  TextColumn get sex => text().withDefault(const Constant('unspecified'))();
  IntColumn get heightCm => integer().nullable()();
  RealColumn get targetWeightKg => real().nullable()();

  IntColumn get targetSbp => integer().withDefault(const Constant(130))();
  IntColumn get targetDbp => integer().withDefault(const Constant(80))();
  BoolColumn get elderMode => boolean().withDefault(const Constant(false))();

  /// 安靜時段（`HH:mm`），兩者皆有值才生效。
  TextColumn get quietStart => text().nullable()();
  TextColumn get quietEnd => text().nullable()();

  /// 血壓分級標準（BpStandard.name）。
  TextColumn get bpStandard =>
      text().withDefault(const Constant('taiwanHome'))();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

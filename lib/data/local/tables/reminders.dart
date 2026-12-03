import 'package:drift/drift.dart';

import 'profiles.dart';

/// 提醒（§5.1 REMINDER）。`timeOfDay` 存 `HH:mm`，`daysOfWeek` 存逗號分隔的 1–7。
@DataClassName('ReminderRow')
class Reminders extends Table {
  TextColumn get id => text()();
  TextColumn get profileId =>
      text().references(Profiles, #id, onDelete: KeyAction.cascade)();

  TextColumn get type => text()();
  TextColumn get timeOfDay => text()();
  TextColumn get daysOfWeek => text().nullable()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

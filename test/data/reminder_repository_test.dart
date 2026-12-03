import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/data/repositories/drift_reminder_repository.dart';
import 'package:vital_kin/domain/entities/profile.dart';
import 'package:vital_kin/domain/entities/reminder.dart';

void main() {
  late AppDatabase db;
  late DriftReminderRepository repo;

  setUp(() async {
    db = AppDatabase.withExecutor(NativeDatabase.memory());
    await DriftProfileRepository(db).save(const Profile(id: 'p', name: '我'));
    repo = DriftReminderRepository(db);
  });

  tearDown(() => db.close());

  test('預設建立早上 07:30 與晚上 21:30 兩個提醒', () async {
    await repo.ensureDefaults('p');
    final reminders = await repo.listForProfile('p');

    expect(reminders, hasLength(2));
    expect(reminders[0].type, ReminderType.bpMorning);
    expect(reminders[0].type.timeLabel, '07:30');
    expect(reminders[1].type, ReminderType.bpEvening);
    expect(reminders[1].type.timeLabel, '21:30');
    expect(reminders.every((r) => r.enabled), isTrue);
  });

  test('重複確保預設不會產生重複列', () async {
    await repo.ensureDefaults('p');
    await repo.ensureDefaults('p');
    expect(await repo.listForProfile('p'), hasLength(2));
  });

  test('可個別關閉提醒', () async {
    await repo.ensureDefaults('p');
    await repo.setEnabled('p', ReminderType.bpEvening, false);

    final reminders = await repo.listForProfile('p');
    final evening =
        reminders.firstWhere((r) => r.type == ReminderType.bpEvening);
    final morning =
        reminders.firstWhere((r) => r.type == ReminderType.bpMorning);
    expect(evening.enabled, isFalse);
    expect(morning.enabled, isTrue);
  });

  test('可調整提醒時間並保留', () async {
    await repo.ensureDefaults('p');
    await repo.setTime('p', ReminderType.bpMorning, '08:15');

    final reminders = await repo.listForProfile('p');
    final morning =
        reminders.firstWhere((r) => r.type == ReminderType.bpMorning);
    expect(morning.timeLabel, '08:15');
    expect(morning.hour, 8);
    expect(morning.minute, 15);
  });
}

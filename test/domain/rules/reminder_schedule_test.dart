import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/domain/rules/reminder_schedule.dart';

void main() {
  final morning = DateTime(2026, 12, 3, 6, 0);
  final afterMorning = DateTime(2026, 12, 3, 8, 0);

  test('今天還沒到時間就排今天', () {
    expect(
      nextReminderAt(now: morning, hour: 7, minute: 30),
      DateTime(2026, 12, 3, 7, 30),
    );
  });

  test('今天已過時間就排明天', () {
    expect(
      nextReminderAt(now: afterMorning, hour: 7, minute: 30),
      DateTime(2026, 12, 4, 7, 30),
    );
  });

  test('當天已量血壓時，今天的提醒順延到明天', () {
    expect(
      nextReminderAt(now: morning, hour: 7, minute: 30, skipToday: true),
      DateTime(2026, 12, 4, 7, 30),
    );
  });

  test('skipToday 不影響本來就在明天的提醒', () {
    expect(
      nextReminderAt(now: afterMorning, hour: 7, minute: 30, skipToday: true),
      DateTime(2026, 12, 4, 7, 30),
    );
  });
}

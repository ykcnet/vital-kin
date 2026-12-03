import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/core/notifications/notification_service.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/data/repositories/drift_reminder_repository.dart';
import 'package:vital_kin/domain/entities/reminder.dart';
import 'package:vital_kin/features/settings/providers/reminder_providers.dart';

/// P1-12：設定頁入口、長輩模式與免責聲明。
void main() {
  Future<void> pumpApp(
    WidgetTester tester,
    AppDatabase db, {
    ReminderScheduler? scheduler,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          reminderSchedulerProvider.overrideWithValue(
            scheduler ?? _FakeScheduler(),
          ),
        ],
        child: const VitalKinApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> createProfile(WidgetTester tester) async {
    await tester.tap(find.text('建立我的資料'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '姓名'), '王大明');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.text('設定').last);
    await tester.pumpAndSettle();
  }

  testWidgets('設定頁顯示個人資料、隱私與版本', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);
    await openSettings(tester);

    expect(find.text('個人資料'), findsOneWidget);
    expect(find.text('王大明 · 目標 130/80'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('安靜時段'), 200);
    expect(find.text('安靜時段'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('版本'), 200);
    expect(find.text('隱私'), findsOneWidget);
    expect(find.text('版本'), findsOneWidget);
  });

  testWidgets('切換長輩模式會寫回個人資料', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);
    await openSettings(tester);

    await tester.tap(find.text('長輩模式'));
    await tester.pumpAndSettle();

    final saved = await DriftProfileRepository(db).get();
    expect(saved?.elderMode, isTrue);
  });

  testWidgets('免責聲明顯示醫療免責文字', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);
    await openSettings(tester);

    await tester.scrollUntilVisible(find.text('免責聲明'), 200);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('免責聲明'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('免責聲明'));
    await tester.pumpAndSettle();

    expect(find.textContaining('不具醫療診斷功能'), findsOneWidget);
  });

  testWidgets('預設提醒為 07:30／21:30，可個別關閉', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final scheduler = _FakeScheduler();
    await pumpApp(tester, db, scheduler: scheduler);
    await createProfile(tester);
    await openSettings(tester);

    await tester.scrollUntilVisible(find.text('晚上血壓'), 200);
    expect(find.text('早上血壓'), findsOneWidget);
    expect(find.text('晚上血壓'), findsOneWidget);
    expect(find.textContaining('07:30'), findsOneWidget);
    expect(find.textContaining('21:30'), findsOneWidget);

    final eveningSwitch = find.descendant(
      of: find.widgetWithText(ListTile, '晚上血壓'),
      matching: find.byType(Switch),
    );
    await tester.ensureVisible(eveningSwitch);
    await tester.pumpAndSettle();
    await tester.tap(eveningSwitch);
    await tester.pumpAndSettle();

    final profile = await DriftProfileRepository(db).get();
    final reminders =
        await DriftReminderRepository(db).listForProfile(profile!.id);
    expect(
      reminders.firstWhere((r) => r.type == ReminderType.bpEvening).enabled,
      isFalse,
    );
    expect(scheduler.synced, isNotEmpty);
  });
  testWidgets('匯出備份前要求設定密碼', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);
    await openSettings(tester);

    await tester.scrollUntilVisible(
      find.text('匯出備份'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('匯出備份'));
    await tester.pumpAndSettle();

    expect(find.text('設定備份密碼'), findsOneWidget);
    expect(find.text('密碼（至少 8 碼）'), findsOneWidget);
  });
  testWidgets('當天已記錄血壓時，提醒同步會跳過今天', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final scheduler = _FakeScheduler();
    await pumpApp(tester, db, scheduler: scheduler);
    await createProfile(tester);

    await tester.tap(find.text('記錄血壓'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '132');
    await tester.enterText(find.widgetWithText(TextFormField, '舒張壓'), '84');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();

    expect(scheduler.lastSkipToday, isTrue);
  });
  testWidgets('刪除全部資料後回到建立畫面', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final scheduler = _FakeScheduler();
    await pumpApp(tester, db, scheduler: scheduler);
    await createProfile(tester);
    await openSettings(tester);

    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.tap(find.text('刪除全部資料'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('刪除全部'));
    await tester.pumpAndSettle();

    expect(find.text('還沒有個人資料'), findsOneWidget);
    expect(await DriftProfileRepository(db).get(), isNull);
    expect(scheduler.cancelAllCalled, isTrue);
  });
}

class _FakeScheduler implements ReminderScheduler {
  bool allowed = true;
  List<Reminder> synced = <Reminder>[];
  bool? lastSkipToday;
  bool cancelAllCalled = false;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> sync(
    List<Reminder> reminders, {
    bool skipToday = false,
    String? quietStart,
    String? quietEnd,
  }) async {
    synced = reminders;
    lastSkipToday = skipToday;
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalled = true;
  }
}






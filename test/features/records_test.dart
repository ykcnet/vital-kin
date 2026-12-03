import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/data/local/app_database.dart';

/// P1-07 驗收：紀錄列表顯示血壓與體重、可刪除。
void main() {
  Future<void> pumpApp(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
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

  Future<void> dismissSnackBars(WidgetTester tester) async {
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
  }

  testWidgets('血壓與體重都出現在紀錄頁，刪除後消失', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);

    // 建立一筆血壓
    await tester.tap(find.text('記錄血壓'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '128');
    await tester.enterText(find.widgetWithText(TextFormField, '舒張壓'), '82');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
    await dismissSnackBars(tester);

    // 建立一筆體重
    await tester.tap(find.text('記錄體重'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '體重'), '68.4');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
    await dismissSnackBars(tester);

    await tester.tap(find.text('紀錄').last);
    await tester.pumpAndSettle();

    expect(find.text('128 / 82'), findsOneWidget);

    // 刪除血壓
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('刪除'));
    await tester.pumpAndSettle();

    expect(find.text('還沒有血壓紀錄'), findsOneWidget);
    final raw = await db.select(db.bpReadings).getSingle();
    expect(raw.deletedAt, isNotNull);

    // 切到體重分頁
    await tester.tap(find.text('體重').last);
    await tester.pumpAndSettle();
    expect(find.text('68.4 kg'), findsOneWidget);
  });

  testWidgets('點擊紀錄可編輯血壓', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);

    await tester.tap(find.text('記錄血壓'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '128');
    await tester.enterText(find.widgetWithText(TextFormField, '舒張壓'), '82');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
    await dismissSnackBars(tester);

    await tester.tap(find.text('紀錄').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('128 / 82'));
    await tester.pumpAndSettle();

    expect(find.textContaining('編輯血壓'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '140');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();

    expect(find.text('140 / 82'), findsOneWidget);
    expect(await db.select(db.bpReadings).get(), hasLength(1));
  });
}






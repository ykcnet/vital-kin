import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/data/local/app_database.dart';

/// P1-04／P1-06 驗收：建立我的資料 → 記錄血壓 → 首頁顯示最新數值。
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

  Future<void> createProfile(WidgetTester tester, String name) async {
    await tester.tap(find.text('建立我的資料'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '姓名'), name);
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
  }

  testWidgets('儲存血壓後首頁顯示數值', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester, '王大明');

    expect(find.text('今天還沒量'), findsOneWidget);

    await tester.tap(find.text('記錄血壓'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '128');
    await tester.enterText(find.widgetWithText(TextFormField, '舒張壓'), '82');
    await tester.enterText(find.widgetWithText(TextFormField, '脈搏'), '74');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();

    expect(find.text('128 / 82 · 脈搏 74'), findsOneWidget);
    expect(find.text('復原'), findsOneWidget);

    await tester.tap(find.text('復原'));
    await tester.pumpAndSettle();
    expect(find.text('今天還沒量'), findsOneWidget);
  });

  testWidgets('收縮壓小於舒張壓時不儲存', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester, '王大明');

    await tester.tap(find.text('記錄血壓'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '80');
    await tester.enterText(find.widgetWithText(TextFormField, '舒張壓'), '120');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();

    expect(find.text('收縮壓需大於舒張壓'), findsOneWidget);
    expect(await db.select(db.bpReadings).get(), isEmpty);
  });

  testWidgets('數值明顯偏高時顯示就醫提醒', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester, '王大明');

    await tester.tap(find.text('記錄血壓'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '185');
    await tester.enterText(find.widgetWithText(TextFormField, '舒張壓'), '125');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();

    expect(find.text('數值明顯偏高'), findsOneWidget);

    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();

    expect(find.text('今天血壓'), findsOneWidget);
    // 已儲存
    expect(await db.select(db.bpReadings).get(), hasLength(1));
  });

  testWidgets('60 秒內重複量測會提示', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester, '王大明');

    Future<void> enterBp() async {
      await tester.tap(find.text('記錄血壓'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '128');
      await tester.enterText(find.widgetWithText(TextFormField, '舒張壓'), '82');
      await tester.drag(find.byType(ListView).last, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
      await tester.pumpAndSettle();
    }

    await enterBp();
    // 移除復原 SnackBar，避免蓋住第二次的儲存按鈕。
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await enterBp();

    expect(await db.select(db.bpReadings).get(), hasLength(1));
    expect(find.text('可能重複'), findsOneWidget);
    await tester.tap(find.text('仍要儲存'));
    await tester.pumpAndSettle();

    expect(await db.select(db.bpReadings).get(), hasLength(2));
  });
}






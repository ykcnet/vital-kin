import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/data/local/app_database.dart';

/// 單人模型：建立「我的資料」→ 首頁顯示 → 編輯後同步更新。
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
    await tester.enterText(find.widgetWithText(TextFormField, '出生年'), '45');
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
  }

  testWidgets('建立我的資料後首頁與「我的」頁都顯示', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);

    await createProfile(tester, '王大明');

    expect(find.text('今天還沒量'), findsOneWidget);
    expect(find.text('王大明'), findsWidgets);

    await tester.tap(find.text('我的').last);
    await tester.pumpAndSettle();

    expect(find.text('王大明'), findsWidgets);
    expect(find.textContaining('民國 45 年'), findsOneWidget);
    expect(find.text('130/80 mmHg'), findsOneWidget);
  });

  testWidgets('編輯我的資料後首頁更新', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);

    await createProfile(tester, '王大明');

    await tester.tap(find.text('我的').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('編輯資料'), 200);
    await tester.tap(find.text('編輯資料'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, '姓名'), '王大明2');
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();

    expect(find.text('王大明2'), findsWidgets);

    await tester.tap(find.text('首頁').last);
    await tester.pumpAndSettle();
    expect(find.text('王大明2'), findsOneWidget);
  });

  testWidgets('姓名為空時不能儲存', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);

    await tester.tap(find.text('建立我的資料'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();

    expect(find.text('必填'), findsOneWidget);
    expect(find.text('我的資料'), findsOneWidget);
  });
}

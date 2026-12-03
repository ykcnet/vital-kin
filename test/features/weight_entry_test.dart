import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/data/local/app_database.dart';

/// P1-05 驗收：體重輸入、0.1 精度、>3 kg 確認。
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

  Future<void> enterWeight(WidgetTester tester, String kg) async {
    await tester.tap(find.text('記錄體重'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '體重'), kg);
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
  }

  testWidgets('儲存體重後首頁顯示 0.1 精度', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);

    expect(find.text('尚未記錄'), findsOneWidget);
    await enterWeight(tester, '68.4');

    expect(find.text('68.4 kg'), findsOneWidget);
  });

  testWidgets('範圍外體重不儲存', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);

    await tester.tap(find.text('記錄體重'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '體重'), '500');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();

    expect(find.text('超出範圍'), findsOneWidget);
    expect(await db.select(db.weightReadings).get(), isEmpty);
  });

  testWidgets('與上次相差超過 3 kg 會要求確認', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);

    await enterWeight(tester, '68.4');
    await enterWeight(tester, '75.0');

    expect(find.text('確認體重'), findsOneWidget);

    await tester.tap(find.text('確定'));
    await tester.pumpAndSettle();

    expect(find.text('75.0 kg'), findsOneWidget);
    expect(await db.select(db.weightReadings).get(), hasLength(2));
  });
}


import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';

/// F-11 長輩模式：首頁簡化、儲存回饋與 5 秒復原。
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

  Future<void> enableElderMode(WidgetTester tester) async {
    await tester.tap(find.text('設定').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('長輩模式'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('首頁').last);
    await tester.pumpAndSettle();
  }

  testWidgets('長輩首頁只留量血壓', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);
    await enableElderMode(tester);

    expect(find.text('今天量了嗎？'), findsOneWidget);
    expect(find.text('記錄血壓'), findsOneWidget);
    expect(find.text('最新體重'), findsNothing);
  });

  testWidgets('儲存後顯示打勾，可 5 秒內復原', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);
    await enableElderMode(tester);

    await tester.tap(find.text('記錄血壓'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, '收縮壓'), '132');
    await tester.enterText(find.widgetWithText(TextFormField, '舒張壓'), '84');
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('儲存'));
    for (var i = 0; i < 10 && find.text('已記錄').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('已記錄'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    final profile = await DriftProfileRepository(db).get();
    final repository = DriftBpReadingRepository(db);
    expect(await repository.listForProfile(profile!.id), hasLength(1));
    expect(find.text('復原'), findsOneWidget);

    await tester.tap(find.text('復原'));
    await tester.pumpAndSettle();
    expect(await repository.listForProfile(profile.id), isEmpty);
  });
}






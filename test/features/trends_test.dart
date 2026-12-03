import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/repositories/drift_bp_reading_repository.dart';
import 'package:vital_kin/data/repositories/drift_profile_repository.dart';
import 'package:vital_kin/data/repositories/drift_weight_reading_repository.dart';
import 'package:vital_kin/domain/entities/bp_reading.dart';
import 'package:vital_kin/domain/entities/weight_reading.dart';

/// P1-08 驗收：血壓／體重趨勢圖、7/30/90 切換、空狀態引導。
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
    await tester.tap(find.text('儲存'));
    await tester.pumpAndSettle();
  }

  Future<void> openTrends(WidgetTester tester) async {
    await tester.tap(find.text('分析').last);
    await tester.pumpAndSettle();
  }

  testWidgets('沒有資料時顯示引導文案', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);
    await openTrends(tester);

    expect(find.text('7 天內還沒有血壓紀錄'), findsOneWidget);
    expect(find.text('記錄血壓'), findsOneWidget);

    await tester.tap(find.text('體重').last);
    await tester.pumpAndSettle();
    expect(find.text('7 天內還沒有體重紀錄'), findsOneWidget);
  });

  testWidgets('血壓與體重圖表可切換區間', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);

    final profile = await DriftProfileRepository(db).get();
    final now = DateTime.now().toUtc();
    await DriftBpReadingRepository(db).save(
      BpReading(
        id: 'bp1',
        profileId: profile!.id,
        measuredAt: now.subtract(const Duration(hours: 2)),
        systolic: 132,
        diastolic: 84,
      ),
    );
    await DriftWeightReadingRepository(db).save(
      WeightReading(
        id: 'w1',
        profileId: profile.id,
        measuredAt: now.subtract(const Duration(hours: 1)),
        weightKg: 68.4,
      ),
    );

    await openTrends(tester);

    expect(find.byKey(const Key('bp-trend-chart')), findsOneWidget);
    expect(find.text('收縮壓'), findsOneWidget);
    expect(find.text('目標 130/80'), findsOneWidget);
    expect(find.text('摘要 · 7 天'), findsOneWidget);
    expect(find.text('達標率'), findsOneWidget);

    await tester.tap(find.text('30 天'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bp-trend-chart')), findsOneWidget);

    await tester.tap(find.text('體重').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('weight-trend-chart')), findsOneWidget);
    expect(find.text('7 日移動平均'), findsOneWidget);
    expect(find.text('摘要 · 7 天'), findsWidgets);
    expect(find.text('筆數'), findsOneWidget);
  });

  testWidgets('14 天以上同時有體重與血壓時顯示觀察', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    await pumpApp(tester, db);
    await createProfile(tester);

    final profile = await DriftProfileRepository(db).get();
    final profileId = profile!.id;
    final bp = DriftBpReadingRepository(db);
    final weights = DriftWeightReadingRepository(db);
    final now = DateTime.now();
    for (var day = 0; day < 14; day++) {
      await bp.save(
        BpReading(
          id: 'ib$day',
          profileId: profileId,
          measuredAt: now.subtract(Duration(days: day)).toUtc(),
          systolic: 130 - day,
          diastolic: 80,
        ),
      );
      await weights.save(
        WeightReading(
          id: 'iw$day',
          profileId: profileId,
          measuredAt: now.subtract(Duration(days: day)).toUtc(),
          weightKg: 70 - day * 0.5,
        ),
      );
    }

    await openTrends(tester);
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('觀察 · 體重與收縮壓'), findsOneWidget);
    expect(find.textContaining('觀察到關聯'), findsOneWidget);
    expect(find.text('722 量測週'), findsOneWidget);
    expect(find.textContaining('0/7 天完成'), findsOneWidget);
  });
}

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/data/local/app_database.dart';

void main() {
  testWidgets('底部導覽可切換五個分頁', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const VitalKinApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('還沒有個人資料'), findsOneWidget);

    for (final (label, marker) in <(String, String)>[
      ('紀錄', '先建立我的資料'),
      ('分析', '先建立我的資料'),
      ('我的', '尚未建立我的資料'),
      ('設定', '個人資料'),
    ]) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(find.text(marker), findsOneWidget, reason: '切換到 $label 失敗');
    }
  });
}

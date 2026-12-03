import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vital_kin/app/app.dart';
import 'package:vital_kin/core/database/database_provider.dart';
import 'package:vital_kin/data/local/app_database.dart';
import 'package:vital_kin/data/sync/sync_service.dart';
import 'package:vital_kin/domain/auth/auth_service.dart';
import 'package:vital_kin/domain/sync/sync_models.dart';
import 'package:vital_kin/features/auth/providers/auth_providers.dart';
import 'package:vital_kin/features/settings/providers/sync_providers.dart';

void main() {
  Future<void> pumpApp(
    WidgetTester tester,
    AppDatabase db,
    AuthService auth, {
    SyncService? sync,
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          authServiceProvider.overrideWithValue(auth),
          if (sync != null) syncServiceProvider.overrideWithValue(sync),
        ],
        child: const VitalKinApp(),
      ),
    );
  }

  testWidgets('Email 驗證碼登入後設定頁顯示帳號', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final auth = _FakeAuthService();
    await pumpApp(tester, db, auth);
    await tester.pumpAndSettle();

    await tester.tap(find.text('設定').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('登入'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'me@example.com',
    );
    await tester.tap(find.text('寄送驗證碼'));
    await tester.pumpAndSettle();
    expect(auth.sentEmail, 'me@example.com');

    await tester.enterText(
      find.widgetWithText(TextFormField, '驗證碼'),
      '123456',
    );
    await tester.tap(find.widgetWithText(FilledButton, '登入').last);
    await tester.pumpAndSettle();

    expect(auth.session, isNotNull);
    expect(find.text('me@example.com'), findsOneWidget);
    expect(find.text('已登入'), findsOneWidget);
  });

  testWidgets('錯誤驗證碼不會登入', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final auth = _FakeAuthService();
    await pumpApp(tester, db, auth);
    await tester.pumpAndSettle();

    await tester.tap(find.text('設定').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('登入'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'me@example.com',
    );
    await tester.tap(find.text('寄送驗證碼'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, '驗證碼'),
      '000000',
    );
    await tester.tap(find.text('登入').last);
    await tester.pumpAndSettle();

    expect(find.text('登入'), findsWidgets);
    expect(auth.session, isNull);
  });
  testWidgets('登入後可立即同步', (tester) async {
    final db = AppDatabase.withExecutor(NativeDatabase.memory());
    addTearDown(db.close);
    final auth = _FakeAuthService()
      ..session = const AuthSession(userId: 'u1', email: 'me@example.com');
    final remote = _FakeSyncRemote();
    await pumpApp(tester, db, auth, sync: SyncService(db, remote));
    await tester.pumpAndSettle();

    expect(remote.pullCalled, isTrue);

    await tester.tap(find.text('設定').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('立即同步'));
    await tester.pumpAndSettle();

    expect(find.textContaining('同步完成'), findsOneWidget);
  });
}

class _FakeSyncRemote implements SyncRemote {
  bool pullCalled = false;

  @override
  Future<void> push(List<SyncChange> changes) async {}

  @override
  Future<List<SyncChange>> pull({DateTime? since}) async {
    pullCalled = true;
    return const <SyncChange>[];
  }
}

class _FakeAuthService implements AuthService {
  AuthSession? session;
  String? sentEmail;

  @override
  Future<AuthSession?> currentSession() async => session;

  @override
  Future<void> sendCode(String email) async {
    sentEmail = email;
  }

  @override
  Future<AuthSession> verifyCode({
    required String email,
    required String code,
  }) async {
    if (code != '123456') throw Exception('驗證碼錯誤');
    session = AuthSession(userId: 'u1', email: email);
    return session!;
  }

  @override
  Future<void> signOut() async {
    session = null;
  }
}

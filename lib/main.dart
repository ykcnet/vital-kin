import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/supabase_config.dart';
import 'core/database/database_key.dart';
import 'core/database/database_provider.dart';
import 'core/database/encrypt_database.dart';
import 'core/notifications/notification_service.dart';
import 'data/local/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.instance.init();
  } catch (_) {
    // 通知初始化失敗不阻擋 App 啟動。
  }

  if (SupabaseConfig.configured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.key,
    );
  }

  final key = await DatabaseKeyStore.loadOrCreate();
  final directory = await getApplicationDocumentsDirectory();
  final file = File('${directory.path}/vital_kin_dev.sqlite');
  await encryptExistingDatabase(file: file, key: key);

  runApp(
    buildApp(
      overrides: <dynamic>[
        appDatabaseProvider.overrideWithValue(
          AppDatabase(file: file, encryptionKey: key),
        ),
      ],
    ),
  );
}

import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/notifications/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.instance.init();
  } catch (_) {
    // 通知初始化失敗不阻擋 App 啟動。
  }
  runApp(buildApp());
}

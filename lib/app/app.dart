import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/notifications/notification_service.dart';
import 'router.dart';
import 'theme/app_theme.dart';

import '../features/profile/providers/profile_providers.dart';

class VitalKinApp extends ConsumerWidget {
  const VitalKinApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elderMode = ref.watch(currentProfileProvider)?.elderMode ?? false;
    final router = ref.watch(routerProvider);
    NotificationService.instance.onTap = router.go;
    return MaterialApp.router(
      title: 'VitalKin',
      theme: AppTheme.build(elderMode: elderMode),
      routerConfig: router,
    );
  }
}

/// 供測試或其他入口建立 root ProviderScope。
Widget buildApp({List<dynamic> overrides = const <dynamic>[]}) => ProviderScope(
      overrides: overrides.cast(),
      child: const VitalKinApp(),
    );

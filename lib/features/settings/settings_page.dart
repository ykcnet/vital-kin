import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/entities/profile.dart';
import '../../domain/entities/reminder.dart';
import '../blood_pressure/providers/bp_providers.dart';
import '../profile/providers/profile_providers.dart';
import '../weight/providers/weight_providers.dart';
import '../auth/providers/auth_providers.dart';
import 'providers/backup_providers.dart';
import 'providers/data_providers.dart';
import 'providers/reminder_providers.dart';
import 'providers/report_providers.dart';
import 'providers/sync_providers.dart';

const String _appVersion = '1.0.0';

/// F-14 設定：個人資料入口、長輩模式、隱私說明與免責聲明。
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _setElderMode(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
    bool enabled,
  ) async {
    try {
      await ref
          .read(myProfileProvider.notifier)
          .save(profile.copyWith(elderMode: enabled));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('儲存失敗：$e')),
        );
      }
    }
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
    Reminder reminder,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute),
      helpText: '選擇提醒時間',
    );
    if (picked == null) return;

    final value = '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    try {
      await ref
          .read(reminderRepositoryProvider)
          .setTime(profile.id, reminder.type, value);
      ref.invalidate(remindersProvider(profile.id));
      ref.invalidate(reminderSyncProvider(profile.id));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('時間設定失敗：$e')),
        );
      }
    }
  }

  Future<void> _pickQuietHours(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
  ) async {
    final start = await showTimePicker(
      context: context,
      initialTime: _timeOf(profile.quietStart) ?? const TimeOfDay(hour: 22, minute: 0),
      helpText: '安靜時段開始',
    );
    if (start == null || !context.mounted) return;
    final end = await showTimePicker(
      context: context,
      initialTime: _timeOf(profile.quietEnd) ?? const TimeOfDay(hour: 7, minute: 0),
      helpText: '安靜時段結束',
    );
    if (end == null) return;

    try {
      await ref.read(myProfileProvider.notifier).save(
            profile.copyWith(
              quietStart: _formatTime(start),
              quietEnd: _formatTime(end),
            ),
          );
      ref.invalidate(reminderSyncProvider(profile.id));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('儲存失敗：$e')),
        );
      }
    }
  }

  Future<void> _clearQuietHours(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
  ) async {
    try {
      await ref
          .read(myProfileProvider.notifier)
          .save(profile.clearQuietHours());
      ref.invalidate(reminderSyncProvider(profile.id));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('儲存失敗：$e')),
        );
      }
    }
  }

  TimeOfDay? _timeOf(String? value) {
    if (value == null) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  Future<void> _setReminder(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
    ReminderType type,
    bool enabled,
  ) async {
    try {
      if (enabled) {
        final allowed =
            await ref.read(reminderSchedulerProvider).requestPermission();
        if (!allowed) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('請在系統設定允許通知')),
            );
          }
          return;
        }
      }
      final repository = ref.read(reminderRepositoryProvider);
      await repository.setEnabled(profile.id, type, enabled);
      ref.invalidate(remindersProvider(profile.id));
      ref.invalidate(reminderSyncProvider(profile.id));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('提醒設定失敗：$e')),
        );
      }
    }
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => const _PasswordDialog(confirm: true),
    );
    if (password == null) return;
    try {
      final file =
          await ref.read(backupServiceProvider).export(password: password);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          subject: 'VitalKin 備份',
          text: 'VitalKin 加密備份，請妥善保管密碼。',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('匯出失敗：$e')),
        );
      }
    }
  }

  Future<void> _exportReport(BuildContext context, WidgetRef ref) async {
    try {
      final file = await ref.read(reportServiceProvider).generate();
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          subject: 'VitalKin 健康報告',
          text: 'VitalKin 健康報告（僅供參考，非診斷）。',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('報告產生失敗：$e')),
        );
      }
    }
  }

  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    try {
      final file = await ref.read(csvServiceProvider).export();
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          subject: 'VitalKin 資料匯出',
          text: 'VitalKin 血壓與體重 CSV。',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV 匯出失敗：$e')),
        );
      }
    }
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('刪除全部資料？'),
        content: const Text('個人資料、血壓、體重與提醒都會刪除，無法復原。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('刪除全部'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;

    try {
      await ref.read(dataMaintenanceProvider).deleteAll();
      try {
        await ref.read(reminderSchedulerProvider).cancelAll();
      } catch (_) {
        // 通知清除失敗不影響資料刪除。
      }
      ref.invalidate(myProfileProvider);
      ref.invalidate(latestBpProvider);
      ref.invalidate(bpReadingsProvider);
      ref.invalidate(latestWeightProvider);
      ref.invalidate(weightReadingsProvider);
      ref.invalidate(remindersProvider);
      ref.invalidate(reminderSyncProvider);
      if (context.mounted) context.go('/');
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('刪除失敗：$e')),
        );
      }
    }
  }

  Future<void> _restoreBackup(BuildContext context, WidgetRef ref) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: '選擇 VitalKin 備份',
      type: FileType.any,
    );
    if (picked.isEmpty || !context.mounted) return;

    final password = await showDialog<String>(
      context: context,
      builder: (context) => const _PasswordDialog(confirm: false),
    );
    if (password == null || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('還原備份？'),
        content: const Text('目前的所有個人資料與紀錄會被備份檔覆蓋，無法復原。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('還原'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;

    try {
      await ref.read(backupServiceProvider).restore(
            bytes: await picked.first.readAsBytes(),
            password: password,
          );
      ref.invalidate(myProfileProvider);
      ref.invalidate(latestBpProvider);
      ref.invalidate(bpReadingsProvider);
      ref.invalidate(latestWeightProvider);
      ref.invalidate(weightReadingsProvider);
      ref.invalidate(remindersProvider);

      final restoredProfile = await ref.read(myProfileProvider.future);
      if (restoredProfile != null) {
        ref.invalidate(reminderSyncProvider(restoredProfile.id));
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已還原備份')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('還原失敗：$e')),
        );
      }
    }
  }

  Future<void> _syncNow(BuildContext context, WidgetRef ref) async {
    final service = ref.read(syncServiceProvider);
    if (service == null) return;
    try {
      final result = await service.sync();
      ref.invalidate(myProfileProvider);
      ref.invalidate(latestBpProvider);
      ref.invalidate(bpReadingsProvider);
      ref.invalidate(latestWeightProvider);
      ref.invalidate(weightReadingsProvider);
      ref.invalidate(remindersProvider);
      ref.invalidate(reminderSyncProvider);
      ref.invalidate(syncStatusProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('同步完成：上傳 ${result.pushed}、下載 ${result.pulled}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('同步失敗：$e')),
        );
      }
    }
  }

  String _syncSubtitle(SyncStatus? status) {
    if (status == null) return '上傳待同步並下載遠端變更';
    final last = status.lastPulledAt?.toLocal();
    final lastLabel = last == null
        ? '尚未同步'
        : '上次同步 ${last.month}/${last.day} '
            '${last.hour.toString().padLeft(2, '0')}:'
            '${last.minute.toString().padLeft(2, '0')}';
    return '待上傳 ${status.pending} 筆 · $lastLabel';
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final service = ref.read(authServiceProvider);
    if (service == null) return;
    try {
      await service.signOut();
      ref.invalidate(authSessionProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('登出失敗：$e')),
        );
      }
    }
  }

  void _showDisclaimer(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('免責聲明'),
        content: const Text(
          '本應用程式僅供個人健康資料記錄與趨勢參考，不具醫療診斷功能，'
          '亦不能取代專業醫療建議。若您對健康狀況有疑慮，請諮詢醫師。'
          '應用程式中的分級、提醒與分析結果僅為參考資訊。',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('關閉'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final authService = ref.watch(authServiceProvider);
    final session = ref.watch(authSessionProvider);
    final syncStatus = ref.watch(syncStatusProvider);
    final reminders =
        profile == null ? null : ref.watch(remindersProvider(profile.id));

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: <Widget>[
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('個人資料'),
              subtitle: Text(
                profile == null
                    ? '尚未建立'
                    : '${profile.name} · 目標 ${profile.targetSbp}/${profile.targetDbp}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/profile'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: session.when(
              loading: () => const ListTile(
                leading: Icon(Icons.cloud_outlined),
                title: Text('帳號與同步'),
                subtitle: Text('載入中…'),
              ),
              error: (e, _) => ListTile(
                leading: const Icon(Icons.cloud_off),
                title: const Text('帳號與同步'),
                subtitle: Text('讀取失敗：$e'),
              ),
              data: (value) {
                if (authService == null) {
                  return const ListTile(
                    leading: Icon(Icons.cloud_off),
                    title: Text('帳號與同步'),
                    subtitle: Text('尚未設定 Supabase'),
                  );
                }
                if (value == null) {
                  return ListTile(
                    leading: const Icon(Icons.login),
                    title: const Text('登入'),
                    subtitle: const Text('Email 驗證碼'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/login'),
                  );
                }
                return Column(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.cloud_done),
                      title: Text(value.email),
                      subtitle: const Text('已登入'),
                      trailing: TextButton(
                        onPressed: () => _signOut(context, ref),
                        child: const Text('登出'),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.sync),
                      title: const Text('立即同步'),
                      subtitle: Text(_syncSubtitle(syncStatus.value)),
                      onTap: () => _syncNow(context, ref),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.text_fields),
              title: const Text('長輩模式'),
              subtitle: const Text('放大字級，只保留必要欄位'),
              value: profile?.elderMode ?? false,
              onChanged: profile == null
                  ? null
                  : (value) =>
                      _setElderMode(context, ref, profile, value),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: <Widget>[
                const ListTile(
                  leading: Icon(Icons.notifications_outlined),
                  title: Text('提醒'),
                ),
                if (profile == null)
                  const ListTile(title: Text('先建立我的資料'))
                else
                  reminders!.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: LinearProgressIndicator(),
                    ),
                    error: (e, _) => ListTile(title: Text('提醒載入失敗：$e')),
                    data: (items) => Column(
                      children: <Widget>[
                        for (final reminder in items)
                          ListTile(
                            leading: Icon(
                              reminder.enabled
                                  ? Icons.notifications_active
                                  : Icons.notifications_off,
                            ),
                            title: Text(reminder.type.label),
                            subtitle: Text(
                              '${reminder.timeLabel} · 點一下可改時間',
                            ),
                            onTap: () => _pickReminderTime(
                              context,
                              ref,
                              profile,
                              reminder,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                IconButton(
                                  onPressed: () => _pickReminderTime(
                                    context,
                                    ref,
                                    profile,
                                    reminder,
                                  ),
                                  icon: const Icon(Icons.schedule),
                                  tooltip: '改時間',
                                ),
                                Switch(
                                  value: reminder.enabled,
                                  onChanged: (value) => _setReminder(
                                    context,
                                    ref,
                                    profile,
                                    reminder.type,
                                    value,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.bedtime_outlined),
                          title: const Text('安靜時段'),
                          subtitle: Text(
                            profile.quietStart == null ||
                                    profile.quietEnd == null
                                ? '關閉'
                                : '${profile.quietStart}–${profile.quietEnd}'
                                    '（此時段不提醒）',
                          ),
                          trailing: profile.quietStart == null
                              ? const Icon(Icons.chevron_right)
                              : IconButton(
                                  onPressed: () =>
                                      _clearQuietHours(context, ref, profile),
                                  icon: const Icon(Icons.clear),
                                  tooltip: '關閉安靜時段',
                                ),
                          onTap: () =>
                              _pickQuietHours(context, ref, profile),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: <Widget>[
                const ListTile(
                  leading: Icon(Icons.backup_outlined),
                  title: Text('備份與還原'),
                ),
                ListTile(
                  leading: const Icon(Icons.upload_file),
                  title: const Text('匯出備份'),
                  subtitle: const Text('密碼加密的 .vkbak 檔，可存雲端硬碟'),
                  onTap: () => _exportBackup(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.settings_backup_restore),
                  title: const Text('還原備份'),
                  subtitle: const Text('會覆蓋目前所有資料'),
                  onTap: () => _restoreBackup(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('匯出 PDF 報告'),
              subtitle: const Text('近 30 天摘要與趨勢，PDF 未加密'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _exportReport(context, ref),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.table_view_outlined),
                  title: const Text('匯出 CSV'),
                  subtitle: const Text('Excel 可讀，含血壓與體重'),
                  onTap: () => _exportCsv(context, ref),
                ),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    '刪除全部資料',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  subtitle: const Text('無法復原'),
                  onTap: () => _deleteAll(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Card(
            child: ListTile(
              leading: Icon(Icons.lock_outline),
              title: Text('隱私'),
              subtitle: Text('健康資料只儲存在這台裝置，不會上傳或分享'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Column(
              children: <Widget>[
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('版本'),
                  trailing: Text(_appVersion),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('免責聲明'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showDisclaimer(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.confirm});

  final bool confirm;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _password.text;
    if (password.length < 8) {
      setState(() => _error = '密碼至少 8 碼');
      return;
    }
    if (widget.confirm && password != _repeat.text) {
      setState(() => _error = '兩次輸入不一致');
      return;
    }
    Navigator.of(context).pop(password);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.confirm ? '設定備份密碼' : '輸入備份密碼'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _password,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(labelText: '密碼（至少 8 碼）'),
          ),
          if (widget.confirm) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _repeat,
              obscureText: true,
              decoration: const InputDecoration(labelText: '再次輸入密碼'),
            ),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('確定')),
      ],
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../domain/entities/profile.dart';
import '../../../domain/rules/age.dart';
import '../providers/profile_providers.dart';

/// 「我的」分頁：單人模型下的個人資料與目標值（F-14）。
class MyProfilePage extends ConsumerWidget {
  const MyProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfile = ref.watch(myProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: asyncProfile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('載入失敗：$e')),
        data: (profile) {
          if (profile == null) {
            return _EmptyProfile(
              onCreate: () => context.push('/profile'),
            );
          }
          return _ProfileDetails(profile: profile);
        },
      ),
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final birthYear = profile.birthYear;
    final age = profile.ageAt(DateTime.now());
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: <Widget>[
        Row(
          children: <Widget>[
            CircleAvatar(
              radius: 28,
              child: Text(
                profile.name.characters.first,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                profile.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Column(
            children: <Widget>[
              _InfoRow(
                label: '出生年',
                value:
                    birthYear == null ? '未設定' : formatBirthYear(birthYear),
              ),
              _InfoRow(
                label: '歲數',
                value: age == null ? '未設定' : '約 $age 歲',
              ),
              _InfoRow(label: '性別', value: profile.sex.label),
              _InfoRow(
                label: '身高',
                value: profile.heightCm == null
                    ? '未設定'
                    : '${profile.heightCm} cm',
              ),
              _InfoRow(
                label: '目標血壓',
                value: '${profile.targetSbp}/${profile.targetDbp} mmHg',
              ),
              _InfoRow(
                label: '長輩模式',
                value: profile.elderMode ? '開啟' : '關閉',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          onPressed: () => context.push('/profile'),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('編輯資料'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      trailing: Text(value),
    );
  }
}

class _EmptyProfile extends StatelessWidget {
  const _EmptyProfile({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.person_outline, size: 56),
            const SizedBox(height: AppSpacing.md),
            Text(
              '尚未建立我的資料',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text('設定出生年、身高與目標血壓，之後就能開始記錄'),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: onCreate, child: const Text('建立我的資料')),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_theme.dart';
import '../../../domain/entities/profile.dart';
import '../../../domain/rules/age.dart';
import '../../../domain/rules/blood_pressure.dart';
import '../../../domain/validators/profile_input_validators.dart';
import '../providers/profile_providers.dart';

/// 建立／編輯「我的資料」（單人模型，F-14）。
class ProfileFormPage extends ConsumerStatefulWidget {
  const ProfileFormPage({super.key});

  @override
  ConsumerState<ProfileFormPage> createState() => _ProfileFormPageState();
}

class _ProfileFormPageState extends ConsumerState<ProfileFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _birthYear;
  late final TextEditingController _height;
  late final TextEditingController _targetSbp;
  late final TextEditingController _targetDbp;

  Sex _sex = Sex.unspecified;
  bool _elderMode = false;
  BpStandard _standard = BpStandard.taiwanHome;
  bool _initialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _birthYear = TextEditingController();
    _height = TextEditingController();
    _targetSbp = TextEditingController(text: '130');
    _targetDbp = TextEditingController(text: '80');
  }

  @override
  void dispose() {
    _name.dispose();
    _birthYear.dispose();
    _height.dispose();
    _targetSbp.dispose();
    _targetDbp.dispose();
    super.dispose();
  }

  void _fillFrom(Profile profile) {
    _initialized = true;
    _name.text = profile.name;
    _birthYear.text = profile.birthYear?.toString() ?? '';
    _height.text = profile.heightCm?.toString() ?? '';
    _targetSbp.text = profile.targetSbp.toString();
    _targetDbp.text = profile.targetDbp.toString();
    _sex = profile.sex;
    _elderMode = profile.elderMode;
    _standard = profile.bpStandard;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final existing = ref.read(myProfileProvider).value;
    final profile = Profile(
      id: existing?.id ?? const Uuid().v4(),
      name: _name.text.trim(),
      birthYear: parseBirthYear(_birthYear.text),
      sex: _sex,
      heightCm: int.tryParse(_height.text.trim()),
      targetWeightKg: existing?.targetWeightKg,
      targetSbp: int.parse(_targetSbp.text.trim()),
      targetDbp: int.parse(_targetDbp.text.trim()),
      elderMode: _elderMode,
      bpStandard: _standard,
    );

    try {
      await ref.read(myProfileProvider.notifier).save(profile);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('儲存失敗：$e')),
        );
      }
    }
  }

  String _message(ProfileFieldError error) {
    return switch (error) {
      ProfileFieldError.empty => '必填',
      ProfileFieldError.notInteger => '請輸入整數',
      ProfileFieldError.outOfRange => '超出可接受範圍',
      ProfileFieldError.nameTooLong => '姓名最多 50 字',
      ProfileFieldError.sbpNotGreaterThanDbp => '收縮壓需大於舒張壓',
      ProfileFieldError.invalidBirthYear => '請輸入民國（如 45）或西元（如 1956）出生年',
    };
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(myProfileProvider);

    if (async.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('我的資料')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (async.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('我的資料')),
        body: Center(child: Text('載入失敗：${async.error}')),
      );
    }

    final profile = async.value;
    if (profile != null && !_initialized) _fillFrom(profile);

    return Scaffold(
      appBar: AppBar(title: const Text('我的資料')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: <Widget>[
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: '姓名'),
              textInputAction: TextInputAction.next,
              validator: (v) {
                final error = ProfileInputValidators.name(v);
                return error == null ? null : _message(error);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _birthYear,
              decoration: InputDecoration(
                labelText: '出生年',
                hintText: '民國 45 或 1956',
              ),
              keyboardType: TextInputType.number,
              validator: (v) {
                final error = ProfileInputValidators.birthYear(v);
                return error == null ? null : _message(error);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<Sex>(
              initialValue: _sex,
              decoration: const InputDecoration(labelText: '性別'),
              items: [
                for (final s in Sex.values)
                  DropdownMenuItem<Sex>(value: s, child: Text(s.label)),
              ],
              onChanged: (s) => setState(() => _sex = s ?? Sex.unspecified),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _height,
              decoration:
                  const InputDecoration(labelText: '身高', suffixText: 'cm'),
              keyboardType: TextInputType.number,
              validator: (v) {
                final error = ProfileInputValidators.heightCm(v);
                return error == null ? null : '身高需在 50–250 cm';
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _targetSbp,
                    decoration: const InputDecoration(labelText: '目標收縮壓'),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final error = ProfileInputValidators.systolic(v) ??
                          ProfileInputValidators.crossBp(
                            systolicRaw: v,
                            diastolicRaw: _targetDbp.text,
                          );
                      return error == null ? null : _message(error);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _targetDbp,
                    decoration: const InputDecoration(labelText: '目標舒張壓'),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final error = ProfileInputValidators.diastolic(v) ??
                          ProfileInputValidators.crossBp(
                            systolicRaw: _targetSbp.text,
                            diastolicRaw: v,
                          );
                      return error == null ? null : _message(error);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<BpStandard>(
              initialValue: _standard,
              decoration: const InputDecoration(labelText: '血壓分級標準'),
              items: <DropdownMenuItem<BpStandard>>[
                for (final standard in BpStandard.values)
                  DropdownMenuItem<BpStandard>(
                    value: standard,
                    child: Text(standard.label),
                  ),
              ],
              onChanged: (value) => setState(
                () => _standard = value ?? BpStandard.taiwanHome,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('長輩模式'),
              subtitle: const Text('放大字級、只保留必要欄位'),
              value: _elderMode,
              onChanged: (v) => setState(() => _elderMode = v),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? '儲存中…' : '儲存'),
          ),
        ),
      ),
    );
  }
}

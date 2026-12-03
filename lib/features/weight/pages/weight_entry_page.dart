import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/ocr/ocr_service.dart';
import '../../../domain/entities/weight_reading.dart';
import '../../../domain/rules/weight_ocr.dart';
import '../../../domain/validators/bp_input_validators.dart';
import '../../profile/providers/profile_providers.dart';
import '../providers/weight_providers.dart';

/// 新增體重（F-02）：0.1 kg 精度；與前次相差 > 3 kg 需確認。
class WeightEntryPage extends ConsumerStatefulWidget {
  const WeightEntryPage({this.existing, super.key});

  /// 有值代表編輯既有紀錄。
  final WeightReading? existing;

  @override
  ConsumerState<WeightEntryPage> createState() => _WeightEntryPageState();
}

class _WeightEntryPageState extends ConsumerState<WeightEntryPage> {
  final _formKey = GlobalKey<FormState>();
  final _weight = TextEditingController();
  final _bodyFat = TextEditingController();
  final _note = TextEditingController();

  DateTime _measuredAt = DateTime.now();
  bool _isFasting = false;
  bool _saving = false;
  bool _ocrBusy = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing == null) return;
    _weight.text = existing.weightKg.toStringAsFixed(1);
    if (existing.bodyFatPct != null) {
      _bodyFat.text = existing.bodyFatPct!.toStringAsFixed(1);
    }
    _note.text = existing.note ?? '';
    _measuredAt = existing.measuredAt.toLocal();
    _isFasting = existing.isFasting ?? false;
  }

  @override
  void dispose() {
    _weight.dispose();
    _bodyFat.dispose();
    _note.dispose();
    super.dispose();
  }

  String _message(BpFieldError error) {
    return switch (error) {
      BpFieldError.empty => '必填',
      BpFieldError.notInteger => '請輸入數字',
      BpFieldError.outOfRange => '超出範圍',
      BpFieldError.sbpNotGreaterThanDbp => '',
    };
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _measuredAt,
      firstDate: DateTime(now.year - 10),
      lastDate: now,
      helpText: '量測日期',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_measuredAt),
      helpText: '量測時間',
    );
    if (time == null || !mounted) return;
    setState(() {
      _measuredAt =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<bool> _confirmLargeJump(double kg) async {
    final profile = ref.read(currentProfileProvider);
    if (profile == null) return true;

    final latest =
        await ref.read(weightReadingRepositoryProvider).latestForProfile(profile.id);
    if (latest == null) return true;

    final diff = (kg - latest.weightKg).abs();
    if (diff <= 3 || !mounted) return true;

    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('確認體重'),
        content: Text(
          '與上次（${latest.weightKg.toStringAsFixed(1)} kg）相差 '
          '${diff.toStringAsFixed(1)} kg，確定輸入正確嗎？',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('返回修改'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('確定'),
          ),
        ],
      ),
    );
    return proceed ?? false;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = ref.read(currentProfileProvider);
    if (profile == null) return;

    setState(() => _saving = true);
    final kg = double.parse(_weight.text.trim());

    if (widget.existing == null && !await _confirmLargeJump(kg)) {
      if (mounted) setState(() => _saving = false);
      return;
    }

    final reading = WeightReading(
      id: widget.existing?.id ?? const Uuid().v4(),
      profileId: profile.id,
      measuredAt: _measuredAt.toUtc(),
      weightKg: kg,
      bodyFatPct: double.tryParse(_bodyFat.text.trim()),
      isFasting: _isFasting,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );

    try {
      await ref.read(weightReadingRepositoryProvider).save(reading);
      ref.invalidate(latestWeightProvider);
      ref.invalidate(weightReadingsProvider(profile.id));
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final container = ProviderScope.containerOf(context, listen: false);
      context.pop();
      if (widget.existing == null) {
        messenger.showSnackBar(
          SnackBar(
            content: const Text('體重已記錄'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: '復原',
              onPressed: () async {
                await container
                    .read(weightReadingRepositoryProvider)
                    .delete(reading.id);
                container.invalidate(latestWeightProvider);
                container.invalidate(weightReadingsProvider(profile.id));
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('儲存失敗：$e')),
        );
      }
    }
  }

  Future<void> _pickAndRecognize() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (image == null || !mounted) return;

    setState(() => _ocrBusy = true);
    try {
      final text = await OcrService().recognize(image.path);
      final weight = parseWeightFromText(text);
      if (!mounted) return;

      if (weight == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('辨識不到體重數字，請重拍或手動輸入')),
        );
        return;
      }

      setState(() => _weight.text = weight.toStringAsFixed(1));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已填入 ${weight.toStringAsFixed(1)} kg，請確認後儲存')),
      );
    } catch (e) {
      debugPrint('Weight OCR failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is OcrException ? e.message : '辨識失敗，請重拍或改用手動輸入',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _ocrBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);
    final canUseOcr = defaultTargetPlatform == TargetPlatform.android;

    return Scaffold(
      appBar: AppBar(title: Text('${widget.existing == null ? '新增' : '編輯'}體重${profile == null ? '' : ' · ${profile.name}'}')),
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
            if (canUseOcr) ...<Widget>[
              OutlinedButton.icon(
                onPressed: _ocrBusy ? null : _pickAndRecognize,
                icon: _ocrBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.document_scanner_outlined),
                label: Text(_ocrBusy ? '辨識中…' : '拍照辨識體重計'),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            TextFormField(
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                labelText: '體重',
                suffixText: 'kg',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final error = BpInputValidators.weight(v);
                return error == null ? null : _message(error);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _bodyFat,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: '體脂率（選填）', suffixText: '%'),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (text.isEmpty) return null;
                final value = double.tryParse(text);
                if (value == null) return '請輸入數字';
                if (value < 1 || value > 70) return '需在 1–70%';
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('量測時間'),
              subtitle: Text(
                '${_measuredAt.year}/${_measuredAt.month}/${_measuredAt.day} '
                '${_measuredAt.hour.toString().padLeft(2, '0')}:'
                '${_measuredAt.minute.toString().padLeft(2, '0')}',
              ),
              trailing: const Icon(Icons.schedule),
              onTap: _pickTime,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('空腹量測'),
              value: _isFasting,
              onChanged: (v) => setState(() => _isFasting = v),
            ),
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(labelText: '備註（選填）'),
              maxLength: 100,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? '儲存中…' : '儲存'),
            ),
          ],
        ),
      ),
    );
  }
}

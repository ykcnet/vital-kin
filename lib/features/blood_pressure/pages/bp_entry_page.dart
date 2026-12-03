import 'package:material_ui/material_ui.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:volume_controller/volume_controller.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/ocr/ocr_service.dart';
import '../../../core/speech/speech_service.dart';
import '../../../domain/entities/bp_reading.dart';
import '../../../domain/rules/blood_pressure.dart';
import '../../../domain/rules/bp_assessment.dart';
import '../../../domain/rules/bp_ocr.dart';
import '../../../domain/rules/speech_bp.dart';
import '../../../domain/rules/voice_volume.dart';
import '../../../domain/validators/bp_input_validators.dart';
import '../../profile/providers/profile_providers.dart';
import '../../settings/providers/reminder_providers.dart';
import '../providers/bp_providers.dart';

/// 新增血壓（S-02）。目標：熟悉使用者 15 秒內完成（F-01）。
class BpEntryPage extends ConsumerStatefulWidget {
  const BpEntryPage({this.existing, super.key});

  /// 有值代表編輯既有紀錄。
  final BpReading? existing;

  @override
  ConsumerState<BpEntryPage> createState() => _BpEntryPageState();
}

class _BpEntryPageState extends ConsumerState<BpEntryPage> {
  final _formKey = GlobalKey<FormState>();
  final _sbp = TextEditingController();
  final _dbp = TextEditingController();
  final _pulse = TextEditingController();
  final _note = TextEditingController();
  final _dbpFocus = FocusNode();
  final _pulseFocus = FocusNode();

  DateTime _measuredAt = DateTime.now();
  String _arm = '左';
  String _posture = '坐';
  bool _medicationTaken = false;
  bool _saving = false;
  bool _ocrBusy = false;
  bool _listening = false;
  final SpeechService _speech = SpeechService();

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing == null) return;
    _sbp.text = existing.systolic.toString();
    _dbp.text = existing.diastolic.toString();
    if (existing.pulse != null) _pulse.text = existing.pulse.toString();
    _note.text = existing.note ?? '';
    _measuredAt = existing.measuredAt.toLocal();
    _arm = existing.arm ?? '左';
    _posture = existing.posture ?? '坐';
    _medicationTaken = existing.medicationTaken ?? false;
  }

  @override
  void dispose() {
    unawaited(_speech.stop());
    _sbp.dispose();
    _dbp.dispose();
    _pulse.dispose();
    _note.dispose();
    _dbpFocus.dispose();
    _pulseFocus.dispose();
    super.dispose();
  }

  String _message(BpFieldError error) {
    return switch (error) {
      BpFieldError.empty => '必填',
      BpFieldError.notInteger => '請輸入數字',
      BpFieldError.outOfRange => '超出範圍',
      BpFieldError.sbpNotGreaterThanDbp => '收縮壓需大於舒張壓',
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
      _measuredAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _toggleSpeech() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    try {
      await _speech.listen(
        onResult: (words) {
          final result = parseBpFromSpeech(words);
          if (result == null || !mounted) return;
          setState(() {
            _sbp.text = result.systolic.toString();
            _dbp.text = result.diastolic.toString();
            if (result.pulse != null) _pulse.text = result.pulse.toString();
          });
        },
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => _listening = false);
          }
        },
      );
      if (mounted) setState(() => _listening = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('語音輸入失敗：$e')),
        );
      }
    }
  }

  Future<void> _pickAndRecognize() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('拍照'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('從相簿選擇'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    setState(() => _ocrBusy = true);
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (image == null) return;

      final text = await OcrService().recognize(image.path);
      final result = parseBpFromText(text);
      if (!mounted) return;

      if (result == null) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('辨識不到血壓數字'),
            content: const Text('請重拍，讓螢幕數字清楚入鏡，或直接手動輸入。'),
            actions: <Widget>[
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('知道了'),
              ),
            ],
          ),
        );
        return;
      }

      setState(() {
        _sbp.text = result.systolic.toString();
        _dbp.text = result.diastolic.toString();
        if (result.pulse != null) _pulse.text = result.pulse.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '已填入 ${result.systolic}/${result.diastolic}，請確認後儲存',
          ),
        ),
      );
    } catch (e) {
      debugPrint('BP OCR failed: $e');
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

  Future<bool> _confirmDuplicate() async {
    final profile = ref.read(currentProfileProvider);
    if (profile == null) return true;

    final duplicated = await ref.read(bpReadingRepositoryProvider).hasReadingWithin(
          profile.id,
          _measuredAt.toUtc(),
        );
    if (!duplicated || !mounted) return true;

    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('可能重複'),
        content: const Text('這個時間附近已經有一筆紀錄，仍要儲存嗎？'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('仍要儲存'),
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
    final elder = profile.elderMode;

    setState(() => _saving = true);
    if (widget.existing == null && !await _confirmDuplicate()) {
      if (mounted) setState(() => _saving = false);
      return;
    }

    final sbp = int.parse(_sbp.text.trim());
    final dbp = int.parse(_dbp.text.trim());
    final pulse = int.tryParse(_pulse.text.trim());
    final assessment = assessBp(systolic: sbp, diastolic: dbp);
    final now = DateTime.now();
    final isBackfilled =
        _measuredAt.isBefore(now.subtract(const Duration(days: 30)));

    final reading = BpReading(
      id: widget.existing?.id ?? const Uuid().v4(),
      profileId: profile.id,
      measuredAt: _measuredAt.toUtc(),
      systolic: sbp,
      diastolic: dbp,
      pulse: pulse,
      arm: _arm,
      posture: _posture,
      medicationTaken: _medicationTaken,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      isOutlier: assessment.isOutlier,
      isBackfilled: isBackfilled,
    );

    try {
      await ref.read(bpReadingRepositoryProvider).save(reading);
      ref.invalidate(latestBpProvider);
      ref.invalidate(bpReadingsProvider(profile.id));
      final reminders = await ref
          .read(reminderRepositoryProvider)
          .listForProfile(profile.id);
      unawaited(
        ref
            .read(reminderSchedulerProvider)
            .sync(
              reminders,
              skipToday: true,
              quietStart: profile.quietStart,
              quietEnd: profile.quietEnd,
            )
            .onError((_, _) {}),
      );

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final container = ProviderScope.containerOf(context, listen: false);
      if (assessment.needsAttention) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('數值明顯偏高'),
            content: const Text('建議與醫師討論，若伴隨不適請立即就醫。'),
            actions: <Widget>[
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('知道了'),
              ),
            ],
          ),
        );
      }
      if (!mounted) return;
      if (elder && widget.existing == null) {
        await _celebrateSave();
        if (!mounted) return;
      }
      context.pop();
      if (widget.existing == null) {
        messenger.showSnackBar(
          SnackBar(
            content: const Text('血壓已記錄'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: '復原',
              onPressed: () async {
                await container
                    .read(bpReadingRepositoryProvider)
                    .delete(reading.id);
                container.invalidate(latestBpProvider);
                container.invalidate(bpReadingsProvider(profile.id));
                container.invalidate(reminderSyncProvider(profile.id));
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

  Future<void> _celebrateSave() async {
    unawaited(HapticFeedback.mediumImpact());
    unawaited(_speakSaved());
    if (!mounted) return;

    unawaited(
      showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 150),
        pageBuilder: (context, _, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.check_circle, size: 140, color: Colors.white),
              const SizedBox(height: AppSpacing.md),
              Text(
                '已記錄',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted) Navigator.of(context, rootNavigator: true).pop();
  }

  Future<void> _speakSaved() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;

    final volume = VolumeController.instance;
    volume.showSystemUI = false;
    double? originalVolume;
    var wasMuted = false;
    try {
      originalVolume = await volume.getVolume();
      wasMuted = await volume.isMuted();
      if (wasMuted) {
        await volume.setMute(false);
      }
      final boost = boostedVolume(originalVolume);
      if (boost != null) {
        await volume.setVolume(boost);
      }

      final tts = FlutterTts();
      await tts.setLanguage('zh-TW');
      await tts.awaitSpeakCompletion(true);
      await tts.speak('已記錄');
    } catch (_) {
      // 音量或語音不可用時不影響儲存。
    } finally {
      try {
        if (wasMuted) {
          await volume.setMute(true);
        } else if (originalVolume != null) {
          await volume.setVolume(originalVolume);
        }
      } catch (_) {
        // 還原失敗不影響流程。
      }
    }
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String? Function(String?) validator,
    TextInputAction action = TextInputAction.next,
    FocusNode? focusNode,
    FocusNode? nextFocus,
    bool optional = false,
    bool autofocus = false,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      keyboardType: TextInputType.number,
      textInputAction: action,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: optional ? '選填' : null,
        border: const OutlineInputBorder(),
      ),
      validator: validator,
      onFieldSubmitted: (_) {
        if (nextFocus != null) {
          nextFocus.requestFocus();
        } else if (action == TextInputAction.next) {
          FocusScope.of(context).nextFocus();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);
    final elder = profile?.elderMode ?? false;
    final canUseOcr =
        !elder && defaultTargetPlatform == TargetPlatform.android;
    final level = _sbp.text.isEmpty || _dbp.text.isEmpty
        ? null
        : classifyBp(
            systolic: int.tryParse(_sbp.text) ?? 0,
            diastolic: int.tryParse(_dbp.text) ?? 0,
            standard: profile?.bpStandard ?? BpStandard.taiwanHome,
          );

    return Scaffold(
      appBar: AppBar(title: Text('${widget.existing == null ? '新增' : '編輯'}血壓${profile == null ? '' : ' · ${profile.name}'}')),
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
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _ocrBusy ? null : _pickAndRecognize,
                    icon: _ocrBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.document_scanner_outlined),
                    label: Text(_ocrBusy ? '辨識中…' : '拍照辨識血壓計'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _toggleSpeech,
                    icon: Icon(_listening ? Icons.mic_off : Icons.mic),
                    label: Text(_listening ? '停止' : '語音輸入'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            _numberField(
              controller: _sbp,
              label: '收縮壓',
              hint: 'mmHg',
              validator: (v) {
                final error = BpInputValidators.systolic(v) ??
                    BpInputValidators.cross(
                      systolicRaw: v,
                      diastolicRaw: _dbp.text,
                    );
                return error == null ? null : _message(error);
              },
              nextFocus: _dbpFocus,
              autofocus: elder,
            ),
            const SizedBox(height: AppSpacing.md),
            _numberField(
              controller: _dbp,
              label: '舒張壓',
              hint: 'mmHg',
              focusNode: _dbpFocus,
              nextFocus: _pulseFocus,
              validator: (v) {
                final error = BpInputValidators.diastolic(v);
                return error == null ? null : _message(error);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _numberField(
              controller: _pulse,
              label: '脈搏',
              hint: 'bpm',
              focusNode: _pulseFocus,
              action: TextInputAction.done,
              optional: true,
              validator: (v) {
                final error = BpInputValidators.pulse(v);
                return error == null ? null : _message(error);
              },
            ),
            if (level != null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${level.label}（參考值，非診斷）',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (!elder) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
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
            ],
            if (!elder)
              ExpansionTile(
              title: const Text('更多（手臂、姿勢、用藥、備註）'),
              tilePadding: EdgeInsets.zero,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: _arm,
                  decoration: const InputDecoration(labelText: '手臂'),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(value: '左', child: Text('左手')),
                    DropdownMenuItem<String>(value: '右', child: Text('右手')),
                  ],
                  onChanged: (v) => setState(() => _arm = v ?? '左'),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: _posture,
                  decoration: const InputDecoration(labelText: '姿勢'),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(value: '坐', child: Text('坐')),
                    DropdownMenuItem<String>(value: '站', child: Text('站')),
                    DropdownMenuItem<String>(value: '臥', child: Text('臥')),
                  ],
                  onChanged: (v) => setState(() => _posture = v ?? '坐'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('已服藥'),
                  value: _medicationTaken,
                  onChanged: (v) => setState(() => _medicationTaken = v),
                ),
                TextFormField(
                  controller: _note,
                  decoration: const InputDecoration(labelText: '備註'),
                  maxLength: 100,
                ),
              ],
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

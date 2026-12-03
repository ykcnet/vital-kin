/// 血壓計照片 OCR 文字解析（F-13）。
///
/// 只負責從文字找數字；UI 必須把結果填進欄位讓使用者確認，不可直接儲存。
library;

/// 解析出的血壓與脈搏（脈搏可能沒有）。
class OcrBpReading {
  const OcrBpReading({
    required this.systolic,
    required this.diastolic,
    this.pulse,
  });

  final int systolic;
  final int diastolic;
  final int? pulse;
}

final RegExp _digits = RegExp(r'\d{2,3}');
final RegExp _fullWidth = RegExp('[０-９]');

/// 從 OCR 文字解析血壓；找不到合理組合時回傳 null。
OcrBpReading? parseBpFromText(String text) {
  final normalized = _normalize(text);
  final systolic = _labeled(
    normalized,
    const <String>['SYS', 'SBP', '收縮壓', '收缩压', '收縮', '收缩', '高壓', '高压'],
  );
  final diastolic = _labeled(
    normalized,
    const <String>['DIA', 'DBP', '舒張壓', '舒张压', '舒張', '舒张', '低壓', '低压'],
  );
  final pulse = _labeled(
    normalized,
    const <String>['PULSE', 'PUL', 'PR', '脈搏', '脉搏', '心率'],
  );

  if (_valid(systolic, diastolic)) {
    return OcrBpReading(
      systolic: systolic!,
      diastolic: diastolic!,
      pulse: _validPulse(pulse) ? pulse : null,
    );
  }

  final numbers = <int>[
    for (final match in _digits.allMatches(normalized))
      int.parse(match.group(0)!),
  ];
  for (var i = 0; i < numbers.length; i++) {
    for (var j = i + 1; j < numbers.length; j++) {
      if (_valid(numbers[i], numbers[j])) {
        final remaining = <int>[
          for (var k = 0; k < numbers.length; k++)
            if (k != i && k != j) numbers[k],
        ];
        final inferredPulse = remaining.where(_validPulse).firstOrNull;
        return OcrBpReading(
          systolic: numbers[i],
          diastolic: numbers[j],
          pulse: inferredPulse,
        );
      }
    }
  }
  return null;
}

int? _labeled(String text, List<String> labels) {
  for (final label in labels) {
    final pattern = RegExp(
      '${RegExp.escape(label)}[^0-9]{0,12}(\\d{2,3})',
      caseSensitive: false,
    );
    final match = pattern.firstMatch(text);
    if (match != null) return int.parse(match.group(1)!);
  }
  return null;
}

bool _valid(int? systolic, int? diastolic) {
  if (systolic == null || diastolic == null) return false;
  return systolic >= 60 &&
      systolic <= 260 &&
      diastolic >= 30 &&
      diastolic <= 160 &&
      systolic > diastolic;
}

bool _validPulse(int? pulse) => pulse != null && pulse >= 30 && pulse <= 200;

String _normalize(String text) {
  return text
      .replaceAllMapped(
        _fullWidth,
        (match) => String.fromCharCode(match.group(0)!.codeUnitAt(0) - 0xFEE0),
      )
      .replaceAll(RegExp(r'[Oo]'), '0')
      .toUpperCase();
}

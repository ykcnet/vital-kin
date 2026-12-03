/// 體重計照片 OCR 文字解析（F-13）。
library;

final RegExp _fullWidth = RegExp('[０-９]');
final RegExp _kgPattern = RegExp(
  r'(\d{2,3}(?:[.,]\d)?)\s*(?:kg|公斤|千克)',
  caseSensitive: false,
);
final RegExp _numberPattern = RegExp(r'\d{2,3}(?:[.,]\d)?');

/// 回傳合理體重（20.0–300.0 kg）；找不到回傳 null。
double? parseWeightFromText(String text) {
  final normalized = _normalize(text);

  final kgMatch = _kgPattern.firstMatch(normalized);
  if (kgMatch != null) {
    final value = _parse(kgMatch.group(1)!);
    if (_valid(value)) return value;
  }

  for (final match in _numberPattern.allMatches(normalized)) {
    final value = _parse(match.group(0)!);
    if (_valid(value)) return value;
  }
  return null;
}

double? _parse(String raw) => double.tryParse(raw.replaceAll(',', '.'));

bool _valid(double? value) => value != null && value >= 20 && value <= 300;

String _normalize(String text) {
  return text
      .replaceAll('．', '.')
      .replaceAll('，', ',')
      .replaceAllMapped(
        _fullWidth,
        (match) =>
            String.fromCharCode(match.group(0)!.codeUnitAt(0) - 0xFEE0),
      );
}

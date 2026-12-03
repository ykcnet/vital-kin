/// 語音血壓輸入：把中文數字轉成阿拉伯數字後，沿用 OCR 的解析規則。
library;

import 'bp_ocr.dart';

/// 例：「收縮壓一百三十五、舒張壓八十五、脈搏七十二」。
OcrBpReading? parseBpFromSpeech(String text) {
  return parseBpFromText(convertChineseNumbers(text));
}

String convertChineseNumbers(String text) {
  const digits = '〇零一二兩三四五六七八九';
  return text.replaceAllMapped(
    RegExp('[$digits十百]+'),
    (match) {
      final value = _parseChinese(match.group(0)!);
      return value?.toString() ?? match.group(0)!;
    },
  );
}

int? _parseChinese(String text) {
  const digitValues = <String, int>{
    '〇': 0,
    '零': 0,
    '一': 1,
    '二': 2,
    '兩': 2,
    '三': 3,
    '四': 4,
    '五': 5,
    '六': 6,
    '七': 7,
    '八': 8,
    '九': 9,
  };

  var total = 0;
  var current = 0;
  var seen = false;
  for (final char in text.split('')) {
    if (digitValues.containsKey(char)) {
      current = digitValues[char]!;
      seen = true;
    } else if (char == '十') {
      total += (current == 0 ? 1 : current) * 10;
      current = 0;
      seen = true;
    } else if (char == '百') {
      total += (current == 0 ? 1 : current) * 100;
      current = 0;
      seen = true;
    }
  }
  if (!seen) return null;
  return total + current;
}

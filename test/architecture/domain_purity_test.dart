import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 分層規則守門測試（README「分層規則」、product-plan §8.5）：
/// `lib/domain` 必須是純 Dart，不得依賴 Flutter、Drift 或 Supabase。
void main() {
  test('lib/domain 不得 import Flutter、Drift、Supabase', () {
    const forbidden = <String>[
      'package:flutter/',
      'package:flutter_test/',
      'package:drift/',
      'package:drift_flutter/',
      'package:supabase',
      'dart:ui',
    ];

    final domainDir = Directory('lib/domain');
    expect(domainDir.existsSync(), isTrue, reason: 'lib/domain 必須存在');

    final violations = <String>[];
    for (final file in domainDir.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      for (final line in file.readAsLinesSync()) {
        final trimmed = line.trimLeft();
        final isSourceDirective = trimmed.startsWith('import ') ||
            trimmed.startsWith('export ') ||
            trimmed.startsWith('part ');
        if (!isSourceDirective) continue;
        for (final bad in forbidden) {
          if (trimmed.contains("'$bad") || trimmed.contains('"$bad')) {
            violations.add('${file.path}: $trimmed');
          }
        }
      }
    }

    expect(violations, isEmpty, reason: 'domain 層出現禁止的依賴：\n${violations.join('\n')}');
  });
}

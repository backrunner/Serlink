import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/settings/application/app_language_settings.dart';
import 'package:serlink/l10n/l10n.dart';

void main() {
  test('inline metadata uses local list punctuation and preserves input', () {
    const fields = ['eu\u00b7west', 'db.example.test'];
    for (final language in [
      AppLanguage.english,
      AppLanguage.simplifiedChinese,
      AppLanguage.japanese,
    ]) {
      final l10n = lookupSerlinkLocalizations(language);
      expect(
        l10n.joinMetadata(fields),
        fields.join(language == AppLanguage.english ? ', ' : '、'),
      );
      expect(l10n.joinMetadata([fields.first]), fields.first);
      expect(l10n.joinMetadata([]), isEmpty);
    }
  });

  test('UI copy avoids dot separators in app and demo sources', () {
    final separator = RegExp(
      r'\s(?:[\u00b7\u2022\u2027\u2219\u22c5\u30fb]|\\u00b7|\\u2022|&middot;|&bull;)\s',
      caseSensitive: false,
    );
    final violations = <String>[];
    final uiFile = RegExp(r'\.(arb|dart|svelte|ts)$');
    for (final root in ['lib', 'website/src']) {
      final files = Directory(root).listSync(recursive: true).whereType<File>();
      for (final file in files) {
        if (!uiFile.hasMatch(file.path) || file.path.contains('/generated/')) {
          continue;
        }
        for (final (index, line) in file.readAsLinesSync().indexed) {
          if (separator.hasMatch(line)) {
            violations.add('${file.path}:${index + 1}');
          }
        }
      }
    }
    expect(violations, isEmpty);
  });
}

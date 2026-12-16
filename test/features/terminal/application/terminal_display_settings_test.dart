import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/database/serlink_database.dart';
import 'package:serlink/features/terminal/application/terminal_display_settings.dart';
import 'package:serlink/features/terminal/data/local_terminal_display_settings_repository.dart';
import 'package:serlink/features/terminal/application/terminal_font_discovery.dart';
import 'package:serlink/features/vault/application/in_memory_vault_service.dart';
import 'package:serlink/features/vault/application/vault_record_repository.dart';
import 'package:serlink/features/vault/application/vault_service.dart';

void main() {
  test('terminal display settings expose selected text style and theme', () {
    const settings = TerminalDisplaySettings(
      themeId: SerlinkTerminalThemeId.highContrast,
      fontSize: 15,
      lineHeight: 1.3,
      scrollbackLines: 20000,
    );

    expect(settings.textStyle.fontSize, 15);
    expect(settings.textStyle.height, 1.3);
    expect(settings.scrollbackLines, 20000);
    expect(settings.terminalTheme.background, const Color(0xFF000000));
  });

  test('terminal text style includes enhanced glyph fallbacks', () {
    const settings = TerminalDisplaySettings(
      fontFamily: 'JetBrainsMono Nerd Font',
    );

    expect(
      settings.textStyle.fontFamilyFallback.first,
      bundledTerminalFontFamily,
    );
    expect(
      settings.textStyle.fontFamilyFallback,
      contains('Symbols Nerd Font Mono'),
    );
    expect(
      settings.textStyle.fontFamilyFallback,
      contains('Noto Sans Mono CJK SC'),
    );
    expect(
      settings.textStyle.fontFamilyFallback,
      isNot(contains('JetBrainsMono Nerd Font')),
    );
  });

  test('terminal text style reserves Nerd Font glyph overhang', () {
    const settings = TerminalDisplaySettings(
      fontFamily: 'MesloLGS NF',
      fontSize: 14,
    );

    final spacing = settings.textStyle.toTextStyle().letterSpacing!;
    expect(spacing, greaterThan(0));
    expect(spacing, lessThanOrEqualTo(1));
  });

  test('ordinary terminal fonts do not add glyph overhang reserve', () {
    const settings = TerminalDisplaySettings(fontFamily: 'JetBrains Mono');

    expect(settings.textStyle.toTextStyle().letterSpacing, 0);
  });

  test('Nerd Font icons use the bundle while ordinary text keeps the selected font', () {
    for (final family in ['Menlo', 'monospace', 'Example for Powerline']) {
      final style = TerminalDisplaySettings(fontFamily: family).textStyle;
      for (final codePoint in [0xe0b0, 0xf120, 0xf0318]) {
        expect(
          style.toTextStyle(codePoint: codePoint).fontFamily,
          bundledTerminalFontFamily,
        );
      }
      // Latin, CJK, emoji and private-use slots outside the bundled icon map.
      for (final codePoint in [
        0x41,
        0x4e2d,
        0x1f600,
        0xe00b,
        0xf1af1,
        0x100000,
      ]) {
        expect(style.toTextStyle(codePoint: codePoint).fontFamily, family);
      }
      expect(style.toTextStyle().fontFamily, family);
    }
  });

  test('selected Nerd Font remains primary for icon glyphs', () {
    for (final family in [
      'Hack Nerd Font Mono',
      'MesloLGS NF',
      'Iosevka NFM',
      'BlexMono NF',
    ]) {
      final style = TerminalDisplaySettings(fontFamily: family).textStyle;
      expect(style.toTextStyle(codePoint: 0xe0b0).fontFamily, family);
    }
  });

  test('full Nerd Font fallbacks are preferred before symbol-only fonts', () {
    final fallbacks = terminalFontFallbackFamilies('JetBrains Mono');

    expect(
      fallbacks.indexOf('JetBrainsMono Nerd Font'),
      lessThan(fallbacks.indexOf('Symbols Nerd Font Mono')),
    );
  });

  test('bundled font is ready without any system font installation', () async {
    final catalog = await const TerminalFontDiscovery(fontDirectories: [])
        .discover();

    expect(catalog.hasNerdFont, isTrue);
    expect(catalog.preferredFontFamily, bundledTerminalFontFamily);
    expect(catalog.preferredFont.isBuiltIn, isTrue);
    expect(
      TerminalFontCatalog.fallback().preferredFontFamily,
      bundledTerminalFontFamily,
    );
    const settings = TerminalDisplaySettings();
    expect(settings.fontFamily, bundledTerminalFontFamily);
    expect(
      settings.textStyle.fontFamilyFallback,
      isNot(contains(bundledTerminalFontFamily)),
    );
    expect(
      TerminalDisplaySettings.fromJson({}).fontFamily,
      bundledTerminalFontFamily,
    );
  });

  test('theme ids have human readable labels', () {
    expect(SerlinkTerminalThemeId.serlinkDark.label, 'Serlink Dark');
    expect(SerlinkTerminalThemeId.serlinkLight.label, 'Serlink Light');
    expect(SerlinkTerminalThemeId.highContrast.label, 'High Contrast');
  });

  test(
    'font catalog prefers terminal-ready Nerd Fonts over ordinary fonts',
    () {
      const catalog = TerminalFontCatalog(
        fonts: [
          TerminalFontCandidate(family: 'Menlo'),
          TerminalFontCandidate(family: 'Example Nerd Font', isNerdFont: true),
          TerminalFontCandidate(
            family: 'Hack Nerd Font Mono',
            isNerdFont: true,
          ),
          TerminalFontCandidate(family: 'monospace', isBuiltIn: true),
        ],
      );

      expect(catalog.hasNerdFont, isTrue);
      expect(catalog.preferredFontFamily, 'Hack Nerd Font Mono');
    },
  );

  test('font catalog never uses Symbols Nerd Font as the primary font', () {
    const catalog = TerminalFontCatalog(
      fonts: [
        TerminalFontCandidate(
          family: 'Symbols Nerd Font Mono',
          isNerdFont: true,
        ),
        TerminalFontCandidate(family: 'Menlo'),
        TerminalFontCandidate(family: 'monospace', isBuiltIn: true),
      ],
    );

    expect(catalog.hasNerdFont, isTrue);
    expect(catalog.preferredFontFamily, 'monospace');
  });

  test('font discovery detects Nerd Font file names', () async {
    final directory = await Directory.systemTemp.createTemp(
      'serlink_terminal_fonts_',
    );
    addTearDown(() async {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    });
    await File(p.join(directory.path, 'JetBrainsMonoNerdFont-Regular.ttf'))
        .create();

    final catalog = await TerminalFontDiscovery(
      fontDirectories: [directory.path],
    ).discover();

    expect(catalog.hasNerdFont, isTrue);
    expect(catalog.containsFamily('JetBrainsMono Nerd Font'), isTrue);
    expect(catalog.preferredFontFamily, bundledTerminalFontFamily);
  });

  test('global terminal settings default to bundled Nerd Font', () async {
    final directory = await Directory.systemTemp.createTemp(
      'serlink_terminal_fonts_',
    );
    addTearDown(() async {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    });
    await File(p.join(directory.path, 'HackNerdFont-Regular.otf')).create();

    final container = ProviderContainer(
      overrides: [
        terminalDisplaySettingsRepositoryProvider.overrideWithValue(
          _FakeTerminalDisplaySettingsRepository(),
        ),
        terminalFontDiscoveryProvider.overrideWithValue(
          TerminalFontDiscovery(fontDirectories: [directory.path]),
        ),
      ],
    );
    addTearDown(container.dispose);

    final settings = await container.read(
      terminalDisplaySettingsProvider.future,
    );

    expect(settings.fontFamily, bundledTerminalFontFamily);
  });

  test('system duplicate retains the bundled font metadata', () async {
    final directory = await Directory.systemTemp.createTemp('serlink_fonts_');
    addTearDown(() => directory.delete(recursive: true));
    await File(p.join(directory.path, 'JetBrainsMonoNerdFontMono-Regular.ttf'))
        .create();
    final catalog = await TerminalFontDiscovery(
      fontDirectories: [directory.path],
    ).discover();
    final matches = catalog.fonts.where(
      (font) => font.family == bundledTerminalFontFamily,
    );
    expect(matches, hasLength(1));
    expect(matches.single.isBuiltIn, isTrue);
  });

  test('saved ordinary and custom Nerd Font choices are preserved', () async {
    for (final family in ['monospace', 'Menlo', 'Hack Nerd Font Mono']) {
      final repository = _FakeTerminalDisplaySettingsRepository()
        ..settings = TerminalDisplaySettings(fontFamily: family);
      final container = ProviderContainer(
        overrides: [
          terminalDisplaySettingsRepositoryProvider.overrideWithValue(
            repository,
          ),
        ],
      );
      addTearDown(container.dispose);
      final settings = await container.read(
        terminalDisplaySettingsProvider.future,
      );
      expect(settings.fontFamily, family);
      expect(
        settings.textStyle.fontFamilyFallback.first,
        bundledTerminalFontFamily,
      );
      container
          .read(terminalDisplaySettingsProvider.notifier)
          .setFontFamily(bundledTerminalFontFamily);
      await Future<void>.delayed(Duration.zero);
      expect(repository.settings!.fontFamily, bundledTerminalFontFamily);
    }
  });

  test('terminal display settings round trip through json', () {
    const settings = TerminalDisplaySettings(
      themeId: SerlinkTerminalThemeId.serlinkLight,
      lightThemeId: SerlinkTerminalThemeId.serlinkDark,
      fontFamily: 'JetBrains Mono',
      fontSize: 16,
      lineHeight: 1.25,
      scrollbackLines: 40000,
    );

    final restored = TerminalDisplaySettings.fromJson(settings.toJson());

    expect(restored.themeId, settings.themeId);
    expect(restored.lightThemeId, settings.lightThemeId);
    expect(restored.fontFamily, settings.fontFamily);
    expect(restored.fontSize, settings.fontSize);
    expect(restored.lineHeight, settings.lineHeight);
    expect(restored.scrollbackLines, settings.scrollbackLines);
  });

  test('terminal theme resolves per app brightness', () {
    const settings = TerminalDisplaySettings(
      themeId: SerlinkTerminalThemeId.highContrast,
      lightThemeId: SerlinkTerminalThemeId.serlinkLight,
    );

    expect(
      settings.terminalThemeFor(Brightness.dark).background,
      const Color(0xFF000000),
    );
    expect(
      settings.terminalThemeFor(Brightness.light).background,
      const Color(0xFFFFFFFF),
    );
  });

  test(
    'terminal display settings read legacy json with default light theme',
    () {
      final restored = TerminalDisplaySettings.fromJson({
        'themeId': 'serlinkLight',
        'fontFamily': 'monospace',
        'fontSize': 14,
        'lineHeight': 1.2,
      });

      expect(restored.themeId, SerlinkTerminalThemeId.serlinkLight);
      expect(restored.lightThemeId, SerlinkTerminalThemeId.serlinkLight);
      expect(restored.scrollbackLines, 10000);
    },
  );

  test(
    'local repository stores global terminal settings without vault',
    () async {
      final database = SerlinkDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final repository = LocalTerminalDisplaySettingsRepository(database);
      const settings = TerminalDisplaySettings(
        themeId: SerlinkTerminalThemeId.highContrast,
        fontFamily: 'JetBrains Mono',
        fontSize: 18,
        lineHeight: 1.4,
        scrollbackLines: 50000,
      );

      await repository.save(settings);

      final restored = await repository.read();
      expect(restored, settings);

      await repository.delete();

      expect(await repository.read(), isNull);
    },
  );

  test('global terminal settings save while vault is uninitialized', () async {
    final database = SerlinkDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        serlinkDatabaseProvider.overrideWithValue(database),
        terminalFontDiscoveryProvider.overrideWithValue(
          const TerminalFontDiscovery(fontDirectories: []),
        ),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(database.close);

    await container.read(terminalDisplaySettingsProvider.future);
    container
        .read(terminalDisplaySettingsProvider.notifier)
        .setTheme(SerlinkTerminalThemeId.serlinkLight);
    await Future<void>.delayed(Duration.zero);

    final settings = await container.read(
      terminalDisplaySettingsProvider.future,
    );
    expect(settings.themeId, SerlinkTerminalThemeId.serlinkLight);
  });

  test('migrates legacy encrypted global terminal settings', () async {
    final vault = InMemoryVaultService(
      config: const VaultCryptoConfig.testing(),
    );
    await vault.initialize(passphrase: 'passphrase');
    final records = InMemoryVaultRecordRepository();
    final legacy = EncryptedTerminalDisplaySettingsRepository(
      vault: vault,
      records: records,
    );
    final database = SerlinkDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final local = LocalTerminalDisplaySettingsRepository(database);
    final repository = MigratingTerminalDisplaySettingsRepository(
      primary: local,
      legacy: legacy,
    );
    const settings = TerminalDisplaySettings(
      themeId: SerlinkTerminalThemeId.highContrast,
      fontFamily: 'JetBrains Mono',
      fontSize: 18,
      lineHeight: 1.4,
      scrollbackLines: 50000,
    );
    await legacy.save(settings);

    final restored = await repository.read();

    expect(restored, settings);
    expect(await local.read(), settings);
    expect(await records.read(terminalDisplaySettingsRecordId), isNull);
  });

  test(
    'encrypted repository stores per-host profiles without plaintext',
    () async {
      final vault = InMemoryVaultService(
        config: const VaultCryptoConfig.testing(),
      );
      await vault.initialize(passphrase: 'passphrase');
      final records = InMemoryVaultRecordRepository();
      final repository = EncryptedTerminalDisplaySettingsRepository(
        vault: vault,
        records: records,
      );
      final hostId = HostId('host-1');
      const settings = TerminalDisplaySettings(
        themeId: SerlinkTerminalThemeId.serlinkLight,
        fontFamily: 'Serlink Test Mono',
        fontSize: 17,
        lineHeight: 1.35,
        scrollbackLines: 30000,
      );

      await repository.saveForHost(hostId, settings);

      final restored = await repository.readForHost(hostId);
      expect(restored, settings);

      final envelopes = await records.list(
        type: EncryptedTerminalDisplaySettingsRepository.hostProfileRecordType,
      );
      expect(envelopes, hasLength(1));
      final serialized = jsonEncode(envelopes.single.toJson());
      expect(serialized, isNot(contains('Serlink Test Mono')));
      expect(serialized, isNot(contains('serlinkLight')));

      await repository.deleteForHost(hostId);

      expect(await repository.readForHost(hostId), isNull);
    },
  );
}

class _FakeTerminalDisplaySettingsRepository
    implements TerminalDisplaySettingsRepository {
  TerminalDisplaySettings? settings;

  @override
  Future<void> delete() async {
    settings = null;
  }

  @override
  Future<TerminalDisplaySettings?> read() async {
    return settings;
  }

  @override
  Future<void> save(TerminalDisplaySettings settings) async {
    this.settings = settings;
  }
}

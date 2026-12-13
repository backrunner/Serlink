import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/mcp/application/agent_config_installer.dart';

void main() {
  late Directory home;
  late AgentConfigInstaller installer;

  const helperPath = '/Applications/Serlink.app/Contents/MacOS/serlink-mcp';

  AgentConfigTarget target(String id) {
    return installer.knownTargets.singleWhere((target) => target.id == id);
  }

  setUp(() {
    home = Directory.systemTemp.createTempSync('serlink-agent-config-test');
    addTearDown(() => home.deleteSync(recursive: true));
    installer = AgentConfigInstaller(homeDirectory: home.path);
  });

  test('detects agents by config file or parent directory', () {
    expect(installer.detectInstalledAgents(), isEmpty);

    Directory('${home.path}/.cursor').createSync();
    File('${home.path}/.claude.json').writeAsStringSync('{}');

    final detected = installer.detectInstalledAgents();
    expect(detected.map((target) => target.id), ['claude-code', 'cursor']);
  });

  test(
    'detects CLI executables and app bundles before first configuration',
    () async {
      final bin = Directory('${home.path}/bin')..createSync();
      final applications = Directory('${home.path}/Applications')..createSync();
      final executable = File('${bin.path}/claude')
        ..writeAsStringSync('#!/bin/sh\n');
      if (!Platform.isWindows) {
        await Process.run('chmod', ['700', executable.path]);
      }
      Directory('${applications.path}/Cursor.app').createSync();
      final detecting = AgentConfigInstaller(
        homeDirectory: home.path,
        environment: {'PATH': bin.path},
        applicationDirectories: [applications.path],
      );
      expect(detecting.detectInstalledAgents().map((t) => t.id), [
        'claude-code',
        'cursor',
      ]);
      expect(Directory('${home.path}/.claude').existsSync(), isFalse);
    },
  );

  test(
    'honors configured roots and recognizes Kimi current user directory',
    () {
      final configured = AgentConfigInstaller(
        homeDirectory: home.path,
        environment: {
          'XDG_CONFIG_HOME': '${home.path}/config',
          'CODEX_HOME': '${home.path}/custom-codex',
        },
      );
      Directory('${home.path}/.kimi').createSync();
      Directory('${home.path}/custom-codex').createSync();
      Directory('${home.path}/config/opencode').createSync(recursive: true);
      expect(configured.detectInstalledAgents().map((t) => t.id), [
        'kimi-code',
        'opencode',
        'codex',
      ]);
      final roots = {
        for (final t in configured.knownTargets) t.id: t.globalSkillsDirectory,
      };
      expect(roots['kimi-code'], '${home.path}/.kimi/skills');
      expect(roots['opencode'], '${home.path}/config/opencode/skills');
      expect(roots['codex'], '${home.path}/.agents/skills');
    },
    // Uses Unix agent locations (XDG_CONFIG_HOME); MCP ships on macOS only.
    skip: Platform.isWindows,
  );

  test(
    'json install merges into an existing config and keeps other keys',
    () async {
      final claude = target('claude-code');
      File(claude.configPath).writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          'theme': 'dark',
          'mcpServers': {
            'other': {'type': 'stdio', 'command': '/usr/local/bin/other'},
          },
        }),
      );

      await installer.install(claude, helperPath: helperPath);

      final merged = jsonDecode(
        File(claude.configPath).readAsStringSync(),
      ) as Map<String, Object?>;
      expect(merged['theme'], 'dark');
      final servers = merged['mcpServers']! as Map<String, Object?>;
      expect((servers['other']! as Map)['command'], '/usr/local/bin/other');
      expect(servers['serlink'], {'type': 'stdio', 'command': helperPath});
      expect(
        installer.statusFor(claude, helperPath: helperPath),
        AgentConfigStatus.installed,
      );

      // The pre-write backup holds the original content.
      final backup = File('${claude.configPath}.serlink-backup');
      expect(backup.existsSync(), isTrue);
      expect(backup.readAsStringSync(), contains('"theme": "dark"'));
    },
  );

  test('json install creates the file and parents when missing', () async {
    final windsurf = target('windsurf');
    await installer.install(windsurf, helperPath: helperPath);

    final written = jsonDecode(
      File(windsurf.configPath).readAsStringSync(),
    ) as Map<String, Object?>;
    expect(written, {
      'mcpServers': {
        'serlink': {'type': 'stdio', 'command': helperPath},
      },
    });
  });

  test('json status detects outdated entries', () async {
    final cursor = target('cursor');
    Directory('${home.path}/.cursor').createSync(recursive: true);
    File(cursor.configPath).writeAsStringSync(
      jsonEncode({
        'mcpServers': {
          'serlink': {'type': 'stdio', 'command': '/old/path/serlink-mcp'},
        },
      }),
    );

    expect(
      installer.statusFor(cursor, helperPath: helperPath),
      AgentConfigStatus.outdated,
    );

    await installer.install(cursor, helperPath: helperPath);
    expect(
      installer.statusFor(cursor, helperPath: helperPath),
      AgentConfigStatus.installed,
    );
  });

  test('json install refuses malformed configs without clobbering', () async {
    final claude = target('claude-code');
    File(claude.configPath).writeAsStringSync('{not json');

    await expectLater(
      installer.install(claude, helperPath: helperPath),
      throwsA(isA<Object>()),
    );
    expect(File(claude.configPath).readAsStringSync(), '{not json');
  });

  test(
    'kimi-code install writes a plain command entry into mcp.json',
    () async {
      final kimi = target('kimi-code');
      Directory('${home.path}/.kimi-code').createSync();

      await installer.install(kimi, helperPath: helperPath);

      final written = jsonDecode(
        File(kimi.configPath).readAsStringSync(),
      ) as Map<String, Object?>;
      expect(written, {
        'mcpServers': {
          'serlink': {'command': helperPath},
        },
      });
      expect(
        installer.statusFor(kimi, helperPath: helperPath),
        AgentConfigStatus.installed,
      );
    },
  );

  test('opencode install writes a local entry under the mcp key', () async {
    final opencode = target('opencode');
    Directory('${home.path}/.config/opencode').createSync(recursive: true);
    File(opencode.configPath).writeAsStringSync(
      jsonEncode({
        r'$schema': 'https://opencode.ai/config.json',
        'model': 'anthropic/claude-sonnet-4-5',
      }),
    );

    await installer.install(opencode, helperPath: helperPath);

    final written = jsonDecode(
      File(opencode.configPath).readAsStringSync(),
    ) as Map<String, Object?>;
    expect(written[r'$schema'], 'https://opencode.ai/config.json');
    expect(written['model'], 'anthropic/claude-sonnet-4-5');
    expect(written['mcp'], {
      'serlink': {
        'type': 'local',
        'command': [helperPath],
        'enabled': true,
      },
    });
    expect(
      installer.statusFor(opencode, helperPath: helperPath),
      AgentConfigStatus.installed,
    );
  });

  test('toml install appends and replaces the serlink section', () async {
    final codex = target('codex');
    Directory('${home.path}/.codex').createSync();
    final configFile = File(codex.configPath)
      ..writeAsStringSync('model = "gpt-5"\n');

    await installer.install(codex, helperPath: helperPath);
    var content = configFile.readAsStringSync();
    expect(content, contains('model = "gpt-5"'));
    expect(content, contains('[mcp_servers.serlink]'));
    expect(content, contains('command = "$helperPath"'));
    expect(
      installer.statusFor(codex, helperPath: helperPath),
      AgentConfigStatus.installed,
    );

    // Reinstalling with a different path replaces the stale section in place.
    const newHelper = '/opt/serlink/serlink-mcp';
    await installer.install(codex, helperPath: newHelper);
    content = configFile.readAsStringSync();
    expect('[mcp_servers.serlink]'.allMatches(content), hasLength(1));
    expect(content, contains('command = "$newHelper"'));
    expect(content, isNot(contains(helperPath)));
    expect(content, contains('model = "gpt-5"'));
    expect(
      installer.statusFor(codex, helperPath: newHelper),
      AgentConfigStatus.installed,
    );
  });

  test('antigravity detection covers config dirs, CLI binary, and app bundles without matching plain ~/.gemini', () async {
    Directory('${home.path}/.gemini').createSync();
    expect(installer.detectInstalledAgents(), isEmpty);

    final bin = Directory('${home.path}/bin')..createSync();
    final agy = File('${bin.path}/agy')..writeAsStringSync('#!/bin/sh\n');
    if (!Platform.isWindows) {
      await Process.run('chmod', ['700', agy.path]);
    }
    final cliInstaller = AgentConfigInstaller(
      homeDirectory: home.path,
      environment: {'PATH': bin.path},
    );
    expect(cliInstaller.detectInstalledAgents().map((t) => t.id), [
      'antigravity',
    ]);

    final applications = Directory('${home.path}/Applications')..createSync();
    Directory('${applications.path}/Antigravity.app').createSync();
    final appInstaller = AgentConfigInstaller(
      homeDirectory: home.path,
      applicationDirectories: [applications.path],
    );
    expect(appInstaller.detectInstalledAgents().map((t) => t.id), [
      'antigravity',
    ]);

    Directory('${home.path}/.gemini/antigravity-cli').createSync();
    expect(installer.detectInstalledAgents().map((t) => t.id), ['antigravity']);
  });

  test('antigravity install writes a plain command entry into ~/.gemini/config/mcp_config.json and preserves other servers', () async {
    Directory('${home.path}/.gemini/config').createSync(recursive: true);
    final antigravity = target('antigravity');
    expect(
      antigravity.configPath,
      '${home.path}/.gemini/config/mcp_config.json',
    );
    expect(
      antigravity.globalSkillsDirectory,
      '${home.path}/.gemini/config/skills',
    );
    File(antigravity.configPath).writeAsStringSync(
      jsonEncode({
        'mcpServers': {
          'other': {
            'command': '/usr/local/bin/other',
            'args': ['--stdio'],
          },
        },
      }),
    );

    await installer.install(antigravity, helperPath: helperPath);

    final written = jsonDecode(
      File(antigravity.configPath).readAsStringSync(),
    ) as Map<String, Object?>;
    expect(written, {
      'mcpServers': {
        'other': {
          'command': '/usr/local/bin/other',
          'args': ['--stdio'],
        },
        'serlink': {'command': helperPath},
      },
    });
    expect(
      installer.statusFor(antigravity, helperPath: helperPath),
      AgentConfigStatus.installed,
    );
    expect(
      installer.statusFor(antigravity, helperPath: '/other/serlink-mcp'),
      AgentConfigStatus.outdated,
    );
  });

  test('antigravity falls back to legacy ~/.gemini/antigravity when ~/.gemini/config and antigravity-cli are absent', () async {
    Directory('${home.path}/.gemini/antigravity').createSync(recursive: true);
    final legacy = target('antigravity');
    expect(
      legacy.configPath,
      '${home.path}/.gemini/antigravity/mcp_config.json',
    );
    expect(
      legacy.globalSkillsDirectory,
      '${home.path}/.gemini/antigravity/skills',
    );

    await installer.install(legacy, helperPath: helperPath);
    final written = jsonDecode(
      File(legacy.configPath).readAsStringSync(),
    ) as Map<String, Object?>;
    expect(written, {
      'mcpServers': {
        'serlink': {'command': helperPath},
      },
    });

    // Once ~/.gemini/config exists, the unified location takes precedence.
    Directory('${home.path}/.gemini/config').createSync(recursive: true);
    final unified = target('antigravity');
    expect(unified.configPath, '${home.path}/.gemini/config/mcp_config.json');
    expect(unified.globalSkillsDirectory, '${home.path}/.gemini/config/skills');
  });
}

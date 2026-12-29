import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/watch/data/watch_planner.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';

/// Opt in with a native macOS binary path. No credentials, network access to
/// external providers, model inference or configuration from the real HOME.
void main() {
  final binary = Platform.environment['SERLINK_TEST_CODEX_BIN'];
  for (final linkedOverride in [false, true]) {
    test(
      'offline Codex excludes private instructions and operational tools '
      '(linked override: $linkedOverride)',
      () async {
        final home = await Directory.systemTemp.createTemp(
          'serlink-watch-cli-',
        );
        addTearDown(() => home.delete(recursive: true));
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        final workspace = await Directory('${home.path}/task').create();
        await File('${home.path}/AGENTS.md')
            .writeAsString('private_global_instruction');
        if (linkedOverride) {
          final linked = await File('${home.path}/personal-rules')
              .writeAsString('private_override_instruction');
          await Link('${home.path}/AGENTS.override.md').create(linked.path);
        }
        await File('${workspace.path}/AGENTS.md')
            .writeAsString('private_project_instruction');
        for (final path in ['skills', '.agents/skills']) {
          final dir = Directory('${home.path}/$path/fixture_skill');
          await dir.create(recursive: true);
          await File('${dir.path}/SKILL.md').writeAsString(
            '---\nname: fixture_skill\ndescription: test\n---\nfixture_skill',
          );
        }
        final observed = Completer<WatchJson>();
        const answer = '{"summary":"offline","command":"uptime"}';
        server.listen((request) async {
          if (request.method != 'POST' || request.uri.path != '/v1/responses') {
            request.response.statusCode = 404;
            await request.response.close();
            return;
          }
          expect(
            request.headers.value(HttpHeaders.authorizationHeader),
            isNull,
          );
          final body = watchJson(
            jsonDecode(await utf8.decoder.bind(request).join()),
          );
          observed.complete(body);
          final stream = request.response
            ..headers.contentType = ContentType('text', 'event-stream');
          final item = {
            'type': 'message',
            'id': 'msg_local',
            'role': 'assistant',
            'status': 'completed',
            'content': [
              {
                'type': 'output_text',
                'text': answer,
                'annotations': <Object?>[],
              },
            ],
          };
          var seq = 0;
          void send(String event, WatchJson payload) {
            final data = jsonEncode({
              'type': event,
              'sequence_number': seq++,
              ...payload,
            });
            stream.write('event: $event\ndata: $data\n\n');
          }

          send('response.created', {
            'response': {
              'id': 'resp_local',
              'status': 'in_progress',
              'output': <Object?>[],
            },
          });
          send('response.output_item.added', {
            'item': {...item, 'status': 'in_progress', 'content': <Object?>[]},
            'output_index': 0,
          });
          send('response.output_text.delta', {
            'item_id': item['id'],
            'output_index': 0,
            'content_index': 0,
            'delta': answer,
          });
          send('response.output_text.done', {
            'item_id': item['id'],
            'output_index': 0,
            'content_index': 0,
            'text': answer,
          });
          send('response.output_item.done', {'item': item, 'output_index': 0});
          send('response.completed', {
            'response': {
              'id': 'resp_local',
              'status': 'completed',
              'output': [item],
            },
          });
          await stream.close();
        });
        final schema = File('${home.path}/schema.json');
        await schema.writeAsString(
          jsonEncode({
            'type': 'object',
            'additionalProperties': false,
            'required': ['summary', 'command'],
            'properties': {
              for (final key in ['summary', 'command']) key: {'type': 'string'},
            },
          }),
        );
        final command = CodexWatchPlanner.launchCommand(binary!, schema.path);
        expect(command.take(2), ['/usr/bin/sandbox-exec', '-p']);
        // Add a network restriction to the actual application profile. The
        // same native CLI is used, but it can only talk to the local fixture.
        command[2] += '(deny network-outbound)(allow network-outbound (remote ip "localhost:*"))';
        expect(command[3], binary);
        final arguments = command.sublist(1);
        arguments.insertAll(arguments.length - 1, [
          '-c',
          'cli_auth_credentials_store="file"',
          '-c',
          'model_provider="fixture"',
          '-c',
          'model_providers.fixture={ name="Fixture",base_url="http://127.0.0.1:${server.port}/v1",wire_api="responses",requires_openai_auth=false,supports_websockets=false}',
          '-m',
          'gpt-5.4',
        ]);
        final cli = CodexWatchPlanner()..bind(binary);
        final process = await Process.start(
          command.first,
          arguments,
          includeParentEnvironment: false,
          workingDirectory: workspace.path,
          environment: {
            'PATH': '/usr/bin:/bin:/usr/sbin:/sbin',
            'CODEX_HOME': home.path,
            'HOME': home.path,
            'USER': 'watch-test',
            'TMPDIR': home.path,
          },
        );
        addTearDown(() => process.kill(ProcessSignal.sigkill));
        final output = process.stdout.transform(utf8.decoder).join();
        final stderr = process.stderr.drain<void>();
        process.stdin.writeln('Synthetic offline watch request');
        await process.stdin.close();
        expect(await process.exitCode.timeout(const Duration(seconds: 15)), 0);
        await stderr;
        final message = await observed.future.timeout(
          const Duration(seconds: 1),
        );
        final body = jsonEncode(message);
        expect(body.contains('fixture_skill'), isFalse);
        expect(
          body.contains('private_override_instruction'),
          isFalse,
          reason: 'Linked override instructions were included',
        );
        expect(
          body.contains('private_global_instruction'),
          isFalse,
          reason: 'Global instructions were included',
        );
        expect(
          body.contains('private_project_instruction'),
          isFalse,
          reason: 'Project instructions were included',
        );
        for (final tool in (message['tools'] as List).cast<WatchJson>()) {
          // A stock CLI may include its noninteractive question schema.
          expect(tool['name'], 'message_user');
          for (final child in (tool['tools'] as List).cast<WatchJson>()) {
            expect(child['name'], 'request_user_input');
          }
        }
        expect(WatchProposal.parse(await output).command, 'uptime');
        // Changing to another executable cannot silently reuse that enrollment.
        final changed = File('${home.path}/codex');
        await changed.writeAsString('#!/bin/sh\nexit 1\n');
        await expectLater(
          cli.propose(changed.path, 'test', {}),
          throwsA(isA<WatchException>()),
        );
      },
      skip: !Platform.isMacOS || binary == null
          ? 'Set SERLINK_TEST_CODEX_BIN to a native Codex binary on macOS.'
          : false,
    );
  }
}

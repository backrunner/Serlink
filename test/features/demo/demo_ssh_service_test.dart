import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/features/demo/demo_ssh_service.dart';
import 'package:serlink/features/sftp/application/sftp_connection.dart';
import 'package:serlink/features/sftp/domain/sftp_entry.dart';
import 'package:serlink/features/ssh/domain/connection_profile.dart';

void main() {
  ConnectionProfileSnapshot snapshot(SessionId sessionId) =>
      ConnectionProfileSnapshot(
        sessionId: sessionId,
        hostId: HostId('demo-host-1'),
        hostname: 'demo.internal',
        port: 22,
        username: 'ops',
        authMethods: const [],
      );

  test('DemoSshService manages shell lifecycle and rejects port forwarding', () async {
    final service = DemoSshService();
    final sessionId = SessionId('demo-sess-1');
    final profile = snapshot(sessionId);

    await service.testConnection(profile);
    expect(await service.probeShell(sessionId: sessionId), isFalse);

    final shell = await service.openShell(profile);
    expect(await service.probeShell(sessionId: sessionId), isTrue);

    await expectLater(
      service.startLocalForward(
        sessionId: sessionId,
        localPort: 8080,
        remoteHost: '127.0.0.1',
        remotePort: 80,
      ),
      throwsUnsupportedError,
    );
    await service.stopLocalForward(sessionId: sessionId);

    await expectLater(
      service.startRemoteForward(
        sessionId: sessionId,
        bindHost: '127.0.0.1',
        bindPort: 9000,
        localHost: '127.0.0.1',
        localPort: 3000,
      ),
      throwsUnsupportedError,
    );
    await service.stopRemoteForward(sessionId: sessionId);

    await expectLater(
      service.startDynamicForward(
        sessionId: sessionId,
        bindHost: '127.0.0.1',
        bindPort: 1080,
      ),
      throwsUnsupportedError,
    );
    await service.stopDynamicForward(sessionId: sessionId);

    await service.dispose();
    await shell.done;
    expect(await service.probeShell(sessionId: sessionId), isFalse);
  });

  test('DemoSftpConnection supports file ops, uploads, downloads, and close errors', () async {
    final service = DemoSshService();
    final conn = await service.openSftp(snapshot(SessionId('demo-sftp-1')));
    final tempDir = await Directory.systemTemp.createTemp('serlink-demo-sftp-');
    addTearDown(() => tempDir.delete(recursive: true));

    await conn.mkdir('/workspace');
    await conn.mkdir('/workspace/sub');
    await conn.writeTextFile('/workspace/sub/hello.txt', 'hello world');
    final preview = await conn.readTextPreview('/workspace/sub/hello.txt', maxBytes: 5);
    expect(preview.text, 'hello');
    expect(preview.truncated, isTrue);
    await expectLater(
      conn.readTextPreview('/workspace/sub/hello.txt', maxBytes: 0),
      throwsArgumentError,
    );

    await conn.chmod(
      '/workspace/sub/hello.txt',
      const SftpPermissions('0644'),
    );
    await expectLater(
      conn.chmod('/workspace/missing.txt', const SftpPermissions('0644')),
      throwsA(isA<FileSystemException>()),
    );

    await conn.rename('/workspace/sub/hello.txt', '/workspace/sub/renamed.txt');
    final entries = await conn.list('/workspace/sub');
    expect(entries.map((e) => e.name), contains('renamed.txt'));

    // Upload single file
    final localFile = File(p.join(tempDir.path, 'upload.txt'));
    await localFile.writeAsString('uploaded-bytes');
    final uploadEvents = await conn
        .upload(
          taskId: TransferTaskId('t1'),
          itemKind: TransferItemKind.file,
          localPath: localFile.path,
          remotePath: '/workspace/sub/uploaded.txt',
        )
        .toList();
    expect(uploadEvents.last.state, TransferState.completed);

    // Upload directory
    final localDir = Directory(p.join(tempDir.path, 'local_dir'));
    await Directory(p.join(localDir.path, 'nested')).create(recursive: true);
    await File(p.join(localDir.path, 'nested', 'a.txt')).writeAsString('dir-a');
    final dirUploadEvents = await conn
        .upload(
          taskId: TransferTaskId('t2'),
          itemKind: TransferItemKind.directory,
          localPath: localDir.path,
          remotePath: '/workspace/uploaded_dir',
        )
        .toList();
    expect(dirUploadEvents.last.state, TransferState.completed);

    // Download single file
    final downloadedFile = File(p.join(tempDir.path, 'downloaded.txt'));
    final dlEvents = await conn
        .download(
          taskId: TransferTaskId('t3'),
          itemKind: TransferItemKind.file,
          remotePath: '/workspace/sub/uploaded.txt',
          localPath: downloadedFile.path,
        )
        .toList();
    expect(dlEvents.last.state, TransferState.completed);
    expect(await downloadedFile.readAsString(), 'uploaded-bytes');

    // Download directory
    final downloadedDir = Directory(p.join(tempDir.path, 'dl_dir'));
    final dirDlEvents = await conn
        .download(
          taskId: TransferTaskId('t4'),
          itemKind: TransferItemKind.directory,
          remotePath: '/workspace/uploaded_dir',
          localPath: downloadedDir.path,
        )
        .toList();
    expect(dirDlEvents.last.state, TransferState.completed);
    expect(
      await File(p.join(downloadedDir.path, 'nested', 'a.txt')).readAsString(),
      'dir-a',
    );
    await expectLater(
      conn
          .download(
            taskId: TransferTaskId('t5'),
            itemKind: TransferItemKind.directory,
            remotePath: '/workspace/missing_dir',
            localPath: p.join(tempDir.path, 'nope'),
          )
          .drain<void>(),
      throwsA(isA<FileSystemException>()),
    );

    // Delete file & directory error checks
    await expectLater(
      conn.deleteFile('/workspace/sub'),
      throwsA(isA<FileSystemException>()),
    );
    await expectLater(
      conn.deleteDirectory('/workspace/sub/renamed.txt', recursive: false),
      throwsA(isA<FileSystemException>()),
    );
    await conn.deleteFile('/workspace/sub/renamed.txt');
    await conn.deleteDirectory('/workspace/uploaded_dir', recursive: true);

    await conn.close();
    await conn.done;
    await expectLater(
      conn.list('/workspace'),
      throwsA(isA<FileSystemException>()),
    );
  });
}

part of 'dartssh2_sftp_connection.dart';

/// Keep verification and suffix I/O on one remote handle. In particular,
/// never reopen the upload destination with CREATE or TRUNCATE.
extension _SftpContinuations on DartSsh2SftpConnection {
  Future<void> _continueFile({
    required TransferTaskId taskId,
    required TransferDirection direction,
    required String localPath,
    required String remotePath,
    required SftpContinuation continuation,
    required _SftpTransferControl transfer,
    required StreamController<TransferProgress> controller,
  }) async {
    const invalid = SftpContinuationException('resume_unavailable');
    final upload = direction == TransferDirection.upload;
    void report(int offset, int bytes, int total, {bool done = false}) {
      _emitTransferProgress(
        controller,
        transfer,
        TransferProgress(
          taskId: taskId,
          state: done ? TransferState.completed : TransferState.running,
          transferredBytes: bytes,
          totalBytes: total,
          resumedFromBytes: offset,
        ),
      );
    }

    try {
      await transfer.waitIfPaused();
      final pathInfo = await _sftp.stat(remotePath, followLink: false);
      if (pathInfo.type != ssh.SftpFileType.regularFile) throw invalid;
      final file = await _sftp.open(
        remotePath,
        mode: upload
            ? ssh.SftpFileOpenMode.read | ssh.SftpFileOpenMode.write
            : ssh.SftpFileOpenMode.read,
      );
      final int offset;
      final int total;
      try {
        final stat = await file.stat();
        final remoteBytes = stat.size;
        if (stat.type != ssh.SftpFileType.regularFile ||
            remoteBytes == null ||
            remoteBytes != pathInfo.size ||
            stat.modifyTime != pathInfo.modifyTime) {
          throw invalid;
        }
        final local = File(localPath);
        await transfer.waitIfPaused();
        if (upload) {
          total = await local.length();
          offset = remoteBytes;
          if (offset <= 0 || offset > total) throw invalid;
          report(offset, offset, total);
          final before = await _hashData(
            file.read(length: offset),
            offset,
            transfer,
          );
          final approved = await _hashData(
            local.openRead(0, offset),
            offset,
            transfer,
          );
          if (before != approved) {
            throw const SftpContinuationException('resume_prefix_mismatch');
          }
          final check = await file.stat();
          if (check.size != offset || check.modifyTime != stat.modifyTime) {
            throw invalid;
          }
          await transfer.waitIfPaused();
          if (offset < total) {
            final writer = file.write(
              local.openRead(offset).map(Uint8List.fromList),
              offset: offset,
              onProgress: (bytes) => report(offset, offset + bytes, total),
            );
            transfer.bindWriter(writer);
            await writer.done;
          }
          transfer.throwIfCanceled();
          if ((await file.stat()).size != total) throw invalid;
        } else {
          total = remoteBytes;
          final previous = File(continuation.previousLocalPath);
          final expected = continuation.sha256;
          if (expected == null ||
              previous.path == local.path ||
              await FileSystemEntity.type(previous.path, followLinks: false) !=
                  FileSystemEntityType.file ||
              await FileSystemEntity.type(local.path, followLinks: false) !=
                  FileSystemEntityType.file ||
              await local.length() != 0) {
            throw invalid;
          }
          offset = await previous.length();
          if (offset <= 0 || offset > total) throw invalid;
          report(offset, offset, total);
          // Copy the prefix to a fresh private file. Only the suffix crosses
          // the network. Verify the assembled bytes before marking completion.
          final sink = await local.open(mode: FileMode.write);
          var written = 0;
          try {
            await for (final chunk in previous.openRead(0, offset)) {
              await transfer.waitIfPaused();
              await sink.writeFrom(chunk);
              written += chunk.length;
            }
            if (written != offset) throw invalid;
            if (offset < total) {
              await for (final chunk in file.read(
                offset: offset,
                length: total - offset,
              )) {
                await transfer.waitIfPaused();
                await sink.writeFrom(chunk);
                written += chunk.length;
                report(offset, written, total);
              }
            }
          } finally {
            await sink.close();
          }
          if (written != total) throw invalid;
          final hash = await _hashData(local.openRead(), total, transfer);
          if (hash != expected) {
            await local.delete();
            throw const SftpContinuationException('checksum_mismatch');
          }
          await _trySetLocalModifiedTime(
            local,
            _modifiedAtFromSftpSeconds(stat.modifyTime),
          );
        }
      } finally {
        await file.close();
      }
      await transfer.waitIfPaused();
      transfer.markCompleted();
      report(offset, total, total, done: true);
    } on Object catch (error, stack) {
      if (!transfer.isCanceled && !controller.isClosed) {
        controller.addError(
          error is SftpContinuationException
              ? error
              : SftpFailureException(mapExternalSftpError(error)),
          stack,
        );
      }
    } finally {
      if (!controller.isClosed) await controller.close();
    }
  }
}

Future<String> _hashData(
  Stream<List<int>> data,
  int size,
  _SftpTransferControl transfer,
) async {
  final sink = const DartSha256().newHashSink();
  var bytes = 0;
  await for (final chunk in data) {
    await transfer.waitIfPaused();
    bytes += chunk.length;
    sink.add(chunk);
  }
  sink.close();
  if (bytes != size) {
    throw const SftpContinuationException('resume_unavailable');
  }
  return (await sink.hash()).bytes
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

import 'dart:io';

class LocalFileSecurity {
  const LocalFileSecurity._();

  static const int _directoryMode = 0x1C0; // 0700
  static const int _fileMode = 0x180; // 0600

  static Future<void> preparePrivateDirectory(Directory directory) async {
    await directory.create(recursive: true);
    await _chmod(directory.path, _directoryMode, '700');
  }

  static Future<void> restrictFile(File file) async {
    if (!await file.exists()) {
      await file.create(recursive: true);
    }
    await _chmod(file.path, _fileMode, '600');
  }

  static Future<void> restrictExistingFile(File file) async {
    if (await file.exists()) {
      await _chmod(file.path, _fileMode, '600');
    }
  }

  static Future<void> _chmod(
    String path,
    int expectedMode,
    String mode,
  ) async {
    if (Platform.isWindows || Platform.isIOS) {
      return;
    }
    try {
      final stat = await FileStat.stat(path);
      if (stat.type == FileSystemEntityType.notFound ||
          (stat.mode & 0x1FF) == expectedMode) {
        return;
      }
      await Process.run('chmod', [mode, path]);
    } on Object {
      // Permission tightening is best-effort across sandboxed or unusual
      // desktop environments. The caller still proceeds with encrypted data.
    }
  }
}

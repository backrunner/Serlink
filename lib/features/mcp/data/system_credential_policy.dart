import 'package:path/path.dart' as p;

/// Only classify known operating-system and login stores. A project key,
/// .env or certificate is not sensitive *by filename* for this policy.
/// This is a lexical check. No local or remote files are opened here.
bool isSystemCredentialPath(
  String operand, {
  String? cwd,
  bool directory = false,
}) {
  var path = operand;
  if (path.startsWith('file://')) path = path.substring(7);
  if (path.isEmpty) return false;
  if (!path.startsWith('/') &&
      !path.startsWith('~') &&
      !path.startsWith(r'$') &&
      cwd != null) {
    path = p.posix.join(cwd, path);
  }
  path = p.posix.normalize(path);
  // macOS exposes the same system files through both names.
  if (path.startsWith('/private/etc/') ||
      path.startsWith('/private/var/') ||
      path == '/private/etc' ||
      path == '/private/var') {
    path = path.substring('/private'.length);
  }
  if (_systemFiles.contains(path) || _systemStores.hasMatch(path)) return true;
  // Directory downloads name only their root. Check known parent directories
  // before the transfer queue can start reading the tree.
  if (directory && (_systemParents.hasMatch(path) || path == '/private')) {
    return true;
  }
  if (path.startsWith('/etc/ssh/ssh_host_')) {
    return !path.endsWith('.pub') &&
        (path.endsWith('_key') || path.contains('*'));
  }

  // For relative paths with unknown cwd, protect explicit login locations
  // such as .ssh/id_ed25519. A known project path /srv/app/.ssh is distinct.
  final home = _homePrefix.firstMatch(path);
  if (home == null && path.startsWith('/')) return false;
  final relative = home == null ? path : path.substring(home.end);
  if (_loginFiles.contains(relative) ||
      _loginStores.hasMatch(relative) ||
      (directory &&
          (_loginFiles.any((file) => file.startsWith('$relative/')) ||
              _loginParents.contains(relative)))) {
    return true;
  }
  if (!relative.startsWith('.ssh/')) return false;
  final name = p.posix.basename(relative);
  if (name.endsWith('.pub') ||
      name.endsWith('.conf') ||
      name.startsWith('known_hosts') ||
      name.startsWith('authorized_keys') ||
      name == 'config') {
    return false;
  }
  return true;
}

const _systemFiles = {
  '/etc/shadow',
  '/etc/shadow-',
  '/etc/gshadow',
  '/etc/gshadow-',
  '/etc/master.passwd',
  '/etc/security/passwd',
  '/etc/krb5.keytab',
  '/etc/ssh/ssh_host_key',
};

final _systemStores = RegExp(
  r'^/(?:etc/ssl/private|etc/pki/tls/private|Library/Keychains|'
  r'var/db/dslocal/nodes/Default/users|run/credentials)(?:/|$)|'
  r'^/proc/(?:self|thread-self|[0-9*]+)/environ$',
);

final _systemParents = RegExp(
  r'^/(?:etc(?:/ssh|/ssl|/pki(?:/tls)?|/security)?|Library|run|'
  r'var(?:/root|/db(?:/dslocal(?:/nodes(?:/Default)?)?)?)?|'
  r'root|(?:home|Users)(?:/[^/]+)?|proc(?:/[0-9]+)?)?$',
);

final _homePrefix = RegExp(
  r'^(?:~[^/]*|\$HOME|\$\{HOME\}|/root|/var/root|/(?:home|Users)/[^/]+)/',
);

const _loginFiles = {
  '.ssh',
  '.aws/credentials',
  '.kube/config',
  '.netrc',
  '.git-credentials',
  '.docker/config.json',
  '.config/gcloud/credentials.db',
  '.config/gcloud/application_default_credentials.json',
  '.gnupg/secring.gpg',
  '.config/gh/hosts.yml',
  '.codex/auth.json',
  'Library/Application Support/com.alkinum.serlink/mcp-server.json',
};

const _loginParents = {'Library', '.gnupg', '.local', '.local/share'};

final _loginStores = RegExp(
  r'^(?:Library/Keychains|\.gnupg/private-keys-v1\.d|'
  r'\.local/share/keyrings)(?:/|$)',
);

/// Match the operation and its input operands, not prose, file extensions,
/// metadata queries or the destination of a write.
bool readsSystemCredentials(
  String executable,
  List<String> args, {
  String? cwd,
}) {
  if (args.isEmpty) return false;
  switch (executable) {
    case 'security':
      if (args.contains('find-generic-password') ||
          args.contains('find-internet-password')) {
        return args.any((arg) => RegExp(r'^-[^-]*[wg]').hasMatch(arg));
      }
      return args.contains('dump-keychain') || args.contains('export');
    case 'secret-tool':
      return args.first == 'lookup' || args.first == 'search';
    case 'keyctl':
      return const {'print', 'read', 'pipe'}.contains(args.first);
    case 'getent':
      return args.any(const {'shadow', 'gshadow'}.contains);
    case 'gpg':
    case 'gpg2':
      return args.any(
        const {'--export-secret-keys', '--export-secret-subkeys'}.contains,
      );
  }

  bool protected(String path) => isSystemCredentialPath(path, cwd: cwd);
  if (executable == 'dd') {
    return args.any(
      (arg) => arg.startsWith('if=') && protected(arg.substring(3)),
    );
  }
  if (_copyCommands.contains(executable)) {
    // A target-directory option moves the destination out of the final
    // positional argument. In that case the last operand is also a source.
    final targetDir = args.any(
      (arg) => arg == '-t' || arg.startsWith('--target-directory'),
    );
    final recursive =
        executable == 'ditto' ||
        args.any(
          (arg) =>
              arg == '--recursive' ||
              arg == '--archive' ||
              RegExp(r'^-[^-]*[aRr]').hasMatch(arg),
        );
    return args
        .take(targetDir ? args.length : args.length - 1)
        .any(
          (path) =>
              isSystemCredentialPath(path, cwd: cwd, directory: recursive),
        );
  }
  if (!_fileReaders.contains(executable)) return false;
  final archive = executable == 'tar' || executable == 'zip';
  // A search pattern can itself be a path. Only inspect the remaining
  // operands when the pattern is the leading non-option argument.
  final start =
      const {'grep', 'egrep', 'fgrep', 'rg', 'ag'}.contains(executable) &&
          !args.first.startsWith('-')
      ? 1
      : 0;
  for (final arg in args.skip(start)) {
    if (arg.startsWith('-') && !arg.contains('=')) continue;
    final equals = arg.indexOf('=');
    var path = equals >= 0 && !arg.startsWith('/')
        ? arg.substring(equals + 1)
        : arg;
    if (path.startsWith('@')) path = path.substring(1);
    if (isSystemCredentialPath(path, cwd: cwd, directory: archive)) return true;
  }
  return false;
}

const _copyCommands = {
  'cp',
  'copy',
  'copy-item',
  'install',
  'rsync',
  'scp',
  'ditto',
};

const _fileReaders = {
  'cat',
  'tac',
  'bat',
  'batcat',
  'head',
  'tail',
  'less',
  'more',
  'most',
  'nl',
  'pr',
  'od',
  'xxd',
  'hexdump',
  'strings',
  'base64',
  'base32',
  'basenc',
  'grep',
  'egrep',
  'fgrep',
  'rg',
  'ag',
  'awk',
  'gawk',
  'mawk',
  'sed',
  'cut',
  'tr',
  'sort',
  'uniq',
  'wc',
  'paste',
  'join',
  'split',
  'diff',
  'cmp',
  'comm',
  'readfile',
  'source',
  '.',
  'type',
  'get-content',
  'gc',
  'select-string',
  'sha1sum',
  'sha256sum',
  'sha512sum',
  'md5sum',
  'shasum',
  'md5',
  'cksum',
  'tar',
  'zip',
  'gzip',
  'xz',
  'zstd',
  'bzip2',
  'zcat',
  'gunzip',
  'cpio',
  'curl',
  'wget',
  'openssl',
  'jq',
  'yq',
  'sqlite3',
  'plutil',
  'iconv',
  'socat',
};

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/runtime/app_profile_lock.dart';
import '../core/security/local_file_security.dart';
import 'database_recovery.dart';

part 'serlink_database.g.dart';

@DataClassName('VaultHeaderRow')
class VaultHeaders extends Table {
  TextColumn get id => text()();
  TextColumn get json => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('EncryptedRecordRow')
class EncryptedRecords extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  IntColumn get schemaVersion => integer()();
  TextColumn get revision => text()();
  BlobColumn get nonce => blob()();
  BlobColumn get mac => blob()();
  BlobColumn get associatedData => blob()();
  BlobColumn get ciphertext => blob()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('VaultBackupEntryRow')
class VaultBackupEntries extends Table {
  TextColumn get id => text()();
  TextColumn get path => text()();
  TextColumn get reason => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get sizeBytes => integer()();
  IntColumn get sourceSchemaVersion => integer().nullable()();
  IntColumn get targetSchemaVersion => integer().nullable()();
  BoolColumn get automatic => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('QuarantinedRecordRow')
class QuarantinedRecords extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  IntColumn get schemaVersion => integer()();
  TextColumn get revision => text()();
  BlobColumn get nonce => blob()();
  BlobColumn get mac => blob()();
  BlobColumn get associatedData => blob()();
  BlobColumn get ciphertext => blob()();
  DateTimeColumn get quarantinedAt => dateTime()();
  TextColumn get reason => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    VaultHeaders,
    EncryptedRecords,
    VaultBackupEntries,
    QuarantinedRecords,
  ],
)
class SerlinkDatabase extends _$SerlinkDatabase {
  SerlinkDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  static const currentSchemaVersion = 9;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createSyncAuxiliaryTables();
      await _createRecordTypeIndex();
      await _createLocalTransferTasksTable();
      await _createLocalMcpActivityTable();
    },
    onUpgrade: (migrator, from, to) async {
      var current = from;
      if (current == 1 && to >= 2) {
        await transaction(() async {
          await migrator.createTable(vaultBackupEntries);
          await migrator.createTable(quarantinedRecords);
        });
        current = 2;
      }
      if (current == 2 && to >= 3) {
        await _createSyncAuxiliaryTables();
        current = 3;
      }
      if (current == 3 && to >= 4) {
        await _createLocalPreferenceTables();
        current = 4;
      }
      if (current == 4 && to >= 5) {
        await _createLocalWebDavSyncSettingsTable();
        current = 5;
      }
      if (current == 5 && to >= 6) {
        await _createSyncRecordBaselinesTable();
        current = 6;
      }
      if (current == 6 && to >= 7) {
        await _createRecordTypeIndex();
        current = 7;
      }
      if (current == 7 && to >= 8) {
        await _createLocalTransferTasksTable();
        current = 8;
      }
      if (current == 8 && to >= 9) {
        await _createLocalMcpActivityTable();
        current = 9;
      }
      if (current == to) {
        return;
      }
      throw DatabaseIntegrityException(
        'database.unsupported_migration',
        'Unsupported Serlink database migration.',
        diagnostic: 'from=$from to=$to',
      );
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createLocalMcpActivityTable() async {
    await transaction(() async {
      await customStatement('''
CREATE TABLE IF NOT EXISTS local_mcp_activity (
  seq INTEGER PRIMARY KEY AUTOINCREMENT,
  vault_id TEXT NOT NULL,
  owner TEXT NOT NULL,
  kind TEXT NOT NULL,
  record_id TEXT NOT NULL,
  envelope_json TEXT NOT NULL,
  UNIQUE (vault_id, record_id)
)
''');
      await customStatement(
        'CREATE INDEX IF NOT EXISTS local_mcp_owner '
        'ON local_mcp_activity(vault_id, owner, seq)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS local_mcp_retention '
        'ON local_mcp_activity(vault_id, kind, seq)',
      );
    });
  }

  Future<void> _createRecordTypeIndex() => customStatement(
    'CREATE INDEX IF NOT EXISTS encrypted_records_type_id '
    'ON encrypted_records(type, id)',
  );

  Future<void> _createLocalTransferTasksTable() => customStatement('''
CREATE TABLE IF NOT EXISTS local_transfer_tasks (
  vault_id TEXT NOT NULL,
  id TEXT NOT NULL,
  envelope_json TEXT NOT NULL,
  PRIMARY KEY (vault_id, id)
)
''');

  Future<void> _createSyncAuxiliaryTables() async {
    await transaction(() async {
      await customStatement('''
CREATE TABLE IF NOT EXISTS sync_staged_snapshots (
  provider_kind TEXT NOT NULL,
  vault_id TEXT NOT NULL,
  manifest BLOB NOT NULL,
  manifest_fingerprint TEXT NOT NULL,
  protocol_version INTEGER NOT NULL,
  header_path TEXT,
  completed_at TEXT NOT NULL,
  PRIMARY KEY (provider_kind, vault_id)
)
''');
      await customStatement('''
CREATE TABLE IF NOT EXISTS sync_staged_objects (
  provider_kind TEXT NOT NULL,
  vault_id TEXT NOT NULL,
  path TEXT NOT NULL,
  bytes BLOB NOT NULL,
  PRIMARY KEY (provider_kind, vault_id, path),
  FOREIGN KEY (provider_kind, vault_id)
    REFERENCES sync_staged_snapshots(provider_kind, vault_id)
    ON DELETE CASCADE
)
''');
      await customStatement('''
CREATE TABLE IF NOT EXISTS sync_pending_resets (
  provider_kind TEXT NOT NULL,
  vault_id TEXT NOT NULL,
  marker BLOB NOT NULL,
  reset_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  PRIMARY KEY (provider_kind, vault_id)
)
''');
      await customStatement('''
CREATE TABLE IF NOT EXISTS cloudkit_sync_shadow_settings (
  vault_id TEXT NOT NULL PRIMARY KEY,
  enabled INTEGER NOT NULL,
  updated_at TEXT NOT NULL
)
''');
      await _createSyncRecordBaselinesTable();
      await _createLocalPreferenceTables();
    });
  }

  Future<void> _createSyncRecordBaselinesTable() async {
    await customStatement('''
CREATE TABLE IF NOT EXISTS sync_record_baselines (
  provider_kind TEXT NOT NULL,
  vault_id TEXT NOT NULL,
  record_id TEXT NOT NULL,
  record_type TEXT NOT NULL,
  revision TEXT NOT NULL,
  modified_at TEXT,
  updated_at TEXT NOT NULL,
  PRIMARY KEY (provider_kind, vault_id, record_id)
)
''');
  }

  Future<void> _createLocalPreferenceTables() async {
    await customStatement('''
CREATE TABLE IF NOT EXISTS local_cloudkit_sync_settings (
  id TEXT NOT NULL PRIMARY KEY,
  enabled INTEGER NOT NULL,
  updated_at TEXT NOT NULL
)
''');
    await _createLocalWebDavSyncSettingsTable();
    await customStatement('''
CREATE TABLE IF NOT EXISTS local_terminal_display_settings (
  id TEXT NOT NULL PRIMARY KEY,
  json TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
''');
  }

  Future<void> _createLocalWebDavSyncSettingsTable() async {
    await customStatement('''
CREATE TABLE IF NOT EXISTS local_webdav_sync_settings (
  id TEXT NOT NULL PRIMARY KEY,
  json TEXT NOT NULL,
  updated_at TEXT NOT NULL
)
''');
  }
}

class SerlinkDatabasePaths {
  const SerlinkDatabasePaths({
    required this.directory,
    required this.databaseFile,
    required this.lockFile,
    required this.automaticBackupDirectory,
    required this.quarantineDirectory,
  });

  final Directory directory;
  final File databaseFile;
  final File lockFile;
  final Directory automaticBackupDirectory;
  final Directory quarantineDirectory;
}

Future<SerlinkDatabasePaths> resolveSerlinkDatabasePaths() async {
  final appDir = await getApplicationSupportDirectory();
  final dbDir = Directory(p.join(appDir.path, 'Serlink'));
  return SerlinkDatabasePaths(
    directory: dbDir,
    databaseFile: File(p.join(dbDir.path, 'serlink.sqlite')),
    lockFile: File(p.join(dbDir.path, 'serlink.lock')),
    automaticBackupDirectory: Directory(
      p.join(dbDir.path, 'backups', 'automatic'),
    ),
    quarantineDirectory: Directory(p.join(dbDir.path, 'quarantine')),
  );
}

LazyDatabase _open() {
  return LazyDatabase(() async {
    final paths = await resolveSerlinkDatabasePaths();
    await LocalFileSecurity.preparePrivateDirectory(paths.directory);
    final existedBefore =
        await paths.databaseFile.exists() &&
        await paths.databaseFile.length() > 0;
    await LocalFileSecurity.restrictFile(paths.databaseFile);
    final profileLock = AppProfileLock.acquire(paths.lockFile);
    try {
      if (existedBefore) {
        await DatabaseMigrationPreflight(
          databaseFile: paths.databaseFile,
          automaticBackupDirectory: paths.automaticBackupDirectory,
        ).run(targetSchemaVersion: SerlinkDatabase.currentSchemaVersion);
      }
      return NativeDatabase.createInBackground(paths.databaseFile)
          .interceptWith(_CloseCallbackQueryInterceptor(profileLock.release));
    } on Object {
      await profileLock.release();
      rethrow;
    }
  });
}

class _CloseCallbackQueryInterceptor extends QueryInterceptor {
  _CloseCallbackQueryInterceptor(this._callback);

  final Future<void> Function() _callback;
  var _closed = false;

  @override
  Future<void> close(QueryExecutor inner) async {
    if (_closed) {
      return;
    }
    _closed = true;
    try {
      await inner.close();
    } finally {
      await _callback();
    }
  }
}

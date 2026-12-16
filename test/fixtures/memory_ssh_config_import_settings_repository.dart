import 'package:serlink/features/settings/application/ssh_config_import_settings.dart';

class MemorySshConfigImportSettingsRepository
    implements SshConfigImportSettingsRepository {
  MemorySshConfigImportSettingsRepository([
    this._settings = const SshConfigImportSettings(),
  ]);

  SshConfigImportSettings _settings;

  @override
  Future<SshConfigImportSettings> read() async => _settings;

  @override
  Future<void> save(SshConfigImportSettings settings) async {
    _settings = settings;
  }

  @override
  Future<SshConfigImportSettings> update(
    SshConfigImportSettings Function(SshConfigImportSettings current) transform,
  ) async {
    _settings = transform(_settings);
    return _settings;
  }
}

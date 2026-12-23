import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/database/serlink_database.dart';
import 'package:serlink/features/sync/application/auto_sync_controller.dart';
import 'package:serlink/features/vault/application/in_memory_vault_service.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink/features/vault/data/drift_vault_repository.dart';

void main() {
  late SerlinkDatabase database;
  late InMemoryVaultService vault;

  setUp(() async {
    database = SerlinkDatabase(NativeDatabase.memory());
    vault = InMemoryVaultService(config: const VaultCryptoConfig.testing());
    await vault.initialize(passphrase: 'good passphrase');
  });

  tearDown(() async {
    await database.close();
  });

  test('persists and filters encrypted record envelopes', () async {
    final repository = DriftVaultRecordRepository(database);
    final password = await vault.encryptRecord(
      id: VaultRecordId('identity-password'),
      type: 'identity.password',
      plaintext: utf8.encode('secret-password'),
    );
    final host = await vault.encryptRecord(
      id: VaultRecordId('host-production'),
      type: 'host',
      plaintext: utf8.encode('hostname=bastion.internal'),
    );

    await repository.upsert(password);
    await repository.upsert(host);

    final restored = await repository.read(password.id);
    expect(restored, isNotNull);
    expect(
      await vault.decryptRecord(restored!),
      utf8.encode('secret-password'),
    );
    expect(await repository.list(type: 'identity.password'), hasLength(1));
    expect(await repository.list(), hasLength(2));
  });

  test('persists vault header json', () async {
    final headerStore = DriftVaultHeaderStore(database);
    final initialized = vault.header;
    expect(initialized, isNotNull);

    await headerStore.save(initialized!);
    final restored = await headerStore.read();

    expect(restored, isNotNull);
    expect(restored!.schemaVersion, initialized.schemaVersion);
    expect(restored.passphraseCiphertext, initialized.passphraseCiphertext);

    await headerStore.clear();

    expect(await headerStore.read(), isNull);
  });

  test('applyBatch atomically upserts and deletes records and notifies after commit', () async {
    final inner = DriftVaultRecordRepository(database);
    final bus = VaultRecordChangeBus();
    addTearDown(bus.close);
    final repository = NotifyingVaultRecordRepository(
      inner: inner,
      changes: bus,
    );

    final initialA = await vault.encryptRecord(
      id: VaultRecordId('host:a'),
      type: 'host',
      plaintext: utf8.encode('host-a-v1'),
    );
    final initialB = await vault.encryptRecord(
      id: VaultRecordId('host:b'),
      type: 'host',
      plaintext: utf8.encode('host-b-v1'),
    );
    await inner.applyBatch(upserts: [initialA, initialB]);
    expect(await inner.list(), hasLength(2));

    final updatedA = await vault.encryptRecord(
      id: VaultRecordId('host:a'),
      type: 'host',
      plaintext: utf8.encode('host-a-v2'),
    );
    final addedC = await vault.encryptRecord(
      id: VaultRecordId('snippet:c'),
      type: 'snippet',
      plaintext: utf8.encode('snippet-c'),
    );

    final observedSnapshotsOnNotify = <int>[];
    final events = <VaultRecordChange>[];
    final sub = bus.stream.listen((change) {
      events.add(change);
    });
    addTearDown(sub.cancel);

    await repository.applyBatch(
      upserts: [updatedA, addedC],
      deletes: [VaultRecordId('host:a'), VaultRecordId('host:b')],
    );
    observedSnapshotsOnNotify.add((await inner.list()).length);

    expect(observedSnapshotsOnNotify, [2]);
    expect(await inner.read(VaultRecordId('host:b')), isNull);
    expect(
      utf8.decode(
        await vault.decryptRecord((await inner.read(VaultRecordId('host:a')))!),
      ),
      'host-a-v2',
    );
    expect(await inner.read(VaultRecordId('snippet:c')), isNotNull);
    expect(
      events.map((e) => '${e.kind.name}:${e.id.value}').toList(),
      ['delete:host:b', 'upsert:host:a', 'upsert:snippet:c'],
    );
  });
}

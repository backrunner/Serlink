import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/sync/data/webdav_sync_provider.dart';
import 'package:serlink/features/sync/domain/sync_provider.dart';
import 'package:webdav_client/webdav_client.dart' as webdav;

void main() {
  final httpsEndpoint = Uri.parse('https://dav.example.com/remote.php/dav');
  final httpEndpoint = Uri.parse('http://dav.example.com/remote.php/dav');

  RemoteManifest sampleManifest({int payloadByte = 1}) => RemoteManifest(
    vaultId: 'vault-1',
    protocolVersion: 1,
    encryptedPayload: [payloadByte, 2, 3],
    headerPath: 'header.json',
    snapshotObjectPaths: const ['records/host-1.enc'],
  );

  test('requires HTTPS unless allowInsecureHttp is enabled', () {
    expect(
      () => WebDavSyncProvider(
        endpoint: httpEndpoint,
        username: 'ops',
        password: 'secret',
      ),
      throwsArgumentError,
    );

    final insecure = WebDavSyncProvider(
      endpoint: httpEndpoint,
      username: 'ops',
      password: 'secret',
      allowInsecureHttp: true,
    );
    expect(insecure, isA<WebDavSyncProvider>());

    final secure = WebDavSyncProvider(
      endpoint: httpsEndpoint,
      username: 'ops',
      password: 'secret',
      pinnedCertificateFingerprint: 'SHA256:abc',
    );
    expect(secure, isA<WebDavSyncProvider>());
  });

  test('capabilities and manifest CRUD handle missing, invalid, and conflicts', () async {
    final fakeClient = _FakeWebDavClient();
    final provider = WebDavSyncProvider(
      endpoint: httpsEndpoint,
      username: 'ops',
      password: 'secret',
      basePath: 'serlink/',
      client: fakeClient,
    );

    final caps = await provider.capabilities();
    expect(caps.kind, SyncProviderKind.webDav);
    expect(caps.requiresTls, isTrue);
    expect(caps.supportsConditionalWrites, isFalse);

    expect(await provider.readManifest(), isNull);

    final m1 = sampleManifest(payloadByte: 1);
    await provider.writeManifestIfUnchanged(m1, null);
    final loaded = await provider.readManifest();
    expect(loaded?.encryptedPayload, [1, 2, 3]);

    final m2 = sampleManifest(payloadByte: 2);
    await provider.writeManifestIfUnchanged(m2, loaded);
    expect((await provider.readManifest())?.encryptedPayload, [2, 2, 3]);

    await expectLater(
      provider.writeManifestIfUnchanged(sampleManifest(payloadByte: 3), m1),
      throwsA(
        isA<SyncProviderException>().having(
          (e) => e.code,
          'code',
          'sync.provider.conflict',
        ),
      ),
    );

    fakeClient.files['/serlink/manifest.json'] = Uint8List.fromList(
      utf8.encode('{bad json'),
    );
    await expectLater(
      provider.readManifest(),
      throwsA(
        isA<SyncProviderException>().having(
          (e) => e.code,
          'code',
          'sync.provider.manifest_invalid',
        ),
      ),
    );
  });

  test('lists, reads, writes, deletes objects and rejects unsafe paths', () async {
    final fakeClient = _FakeWebDavClient();
    final provider = WebDavSyncProvider(
      endpoint: httpsEndpoint,
      username: 'ops',
      password: 'secret',
      basePath: '/',
      client: fakeClient,
    );

    await provider.writeObject(const RemoteObjectRef('records/b.enc'), [2]);
    await provider.writeObject(const RemoteObjectRef('records/a.enc'), [1]);
    expect(
      await provider.readObject(const RemoteObjectRef('records/a.enc')),
      [1],
    );

    fakeClient.extraDirEntries = [
      webdav.File(path: '/records/subdir', isDir: true),
      webdav.File(path: '/records/../escape.enc', isDir: false),
      webdav.File(path: null, isDir: false),
    ];
    final listed = await provider.listRecordObjects(prefix: 'records');
    expect(listed.map((r) => r.path).toList(), [
      'records/a.enc',
      'records/b.enc',
    ]);

    await provider.deleteObject(const RemoteObjectRef('records/a.enc'));
    expect(fakeClient.files.containsKey('/records/a.enc'), isFalse);

    for (final invalid in ['', '/abs', r'a\b', 'a/../b', 'a/./b', 'a//b']) {
      await expectLater(
        provider.readObject(RemoteObjectRef(invalid)),
        throwsA(
          isA<SyncProviderException>().having(
            (e) => e.code,
            'code',
            'sync.provider.invalid_object_ref',
          ),
        ),
      );
    }
  });

  test('maps HTTP status codes and DioException types to SyncProviderException', () async {
    final req = RequestOptions(path: '/serlink/manifest.json');
    final statusExpectations = <int, String>{
      401: 'sync.provider.authentication_failed',
      403: 'sync.provider.forbidden',
      404: 'sync.provider.not_found',
      409: 'sync.provider.partial_upload',
      423: 'sync.provider.locked',
      507: 'sync.provider.quota_exceeded',
      503: 'sync.provider.server_error',
      418: 'sync.provider.http_error',
    };

    for (final entry in statusExpectations.entries) {
      final fakeClient = _FakeWebDavClient()
        ..nextError = DioException(
          requestOptions: req,
          response: Response<void>(requestOptions: req, statusCode: entry.key),
          type: DioExceptionType.badResponse,
        );
      final provider = WebDavSyncProvider(
        endpoint: httpsEndpoint,
        username: 'ops',
        password: 'secret',
        client: fakeClient,
      );
      await expectLater(
        provider.readObject(const RemoteObjectRef('records/a.enc')),
        throwsA(
          isA<SyncProviderException>()
              .having((e) => e.code, 'code', entry.value)
              .having((e) => e.statusCode, 'statusCode', entry.key),
        ),
      );
    }

    final typeExpectations = <DioExceptionType, String>{
      DioExceptionType.connectionTimeout: 'sync.provider.timeout',
      DioExceptionType.sendTimeout: 'sync.provider.timeout',
      DioExceptionType.receiveTimeout: 'sync.provider.timeout',
      DioExceptionType.connectionError: 'sync.provider.network_unavailable',
      DioExceptionType.cancel: 'sync.provider.cancelled',
      DioExceptionType.badResponse: 'sync.provider.http_error',
      DioExceptionType.unknown: 'sync.provider.unavailable',
    };

    for (final entry in typeExpectations.entries) {
      final fakeClient = _FakeWebDavClient()
        ..nextError = DioException(requestOptions: req, type: entry.key);
      final provider = WebDavSyncProvider(
        endpoint: httpsEndpoint,
        username: 'ops',
        password: 'secret',
        client: fakeClient,
      );
      await expectLater(
        provider.writeObject(const RemoteObjectRef('records/a.enc'), [1]),
        throwsA(
          isA<SyncProviderException>().having(
            (e) => e.code,
            'code',
            entry.value,
          ),
        ),
      );
    }

    // Non-Dio errors across all client methods map to sync.provider.unavailable.
    for (final op in <Future<void> Function(WebDavSyncProvider)>[
      (p) => p.writeManifest(sampleManifest()),
      (p) => p.listRecordObjects(),
      (p) => p.readObject(const RemoteObjectRef('records/a.enc')),
      (p) => p.deleteObject(const RemoteObjectRef('records/a.enc')),
    ]) {
      final fakeClient = _FakeWebDavClient()..nextError = StateError('boom');
      final provider = WebDavSyncProvider(
        endpoint: httpsEndpoint,
        username: 'ops',
        password: 'secret',
        client: fakeClient,
      );
      await expectLater(
        op(provider),
        throwsA(
          isA<SyncProviderException>().having(
            (e) => e.code,
            'code',
            'sync.provider.unavailable',
          ),
        ),
      );
    }
  });

  test('maps TLS badCertificate failures with untrusted, not-yet-valid, expired, and changed pins', () async {
    final req = RequestOptions(path: '/serlink/manifest.json');
    final now = DateTime.now().toUtc();

    final scenarios = [
      (
        cert: null,
        pin: null,
        containsMessage: 'validation failed',
      ),
      (
        cert: _FakeCertificate(
          der: Uint8List.fromList([1, 2, 3]),
          startValidity: now.add(const Duration(days: 5)),
          endValidity: now.add(const Duration(days: 30)),
        ),
        pin: null,
        containsMessage: 'not valid yet',
      ),
      (
        cert: _FakeCertificate(
          der: Uint8List.fromList([4, 5, 6]),
          startValidity: now.subtract(const Duration(days: 30)),
          endValidity: now.subtract(const Duration(days: 1)),
        ),
        pin: null,
        containsMessage: 'untrusted',
      ),
      (
        cert: _FakeCertificate(
          der: Uint8List.fromList([7, 8, 9]),
          startValidity: now.subtract(const Duration(days: 1)),
          endValidity: now.add(const Duration(days: 30)),
        ),
        pin: 'SHA256:different',
        containsMessage: 'changed',
      ),
    ];

    for (final s in scenarios) {
      final fakeClient = _FakeWebDavClient()
        ..nextError = DioException(
          requestOptions: req,
          type: DioExceptionType.badCertificate,
          error: s.cert,
        );
      final provider = WebDavSyncProvider(
        endpoint: httpsEndpoint,
        username: 'ops',
        password: 'secret',
        pinnedCertificateFingerprint: s.pin,
        client: fakeClient,
      );
      await expectLater(
        provider.readManifest(),
        throwsA(
          isA<SyncProviderException>()
              .having((e) => e.code, 'code', 'sync.provider.tls_certificate_failed')
              .having((e) => e.message, 'message', contains(s.containsMessage)),
        ),
      );
    }
  });

  test('deduplicates mkdirAll per parent directory and retries after failure', () async {
    final fakeClient = _FakeWebDavClient()
      ..nextError = DioException(
        requestOptions: RequestOptions(path: '/serlink/records'),
        type: DioExceptionType.connectionTimeout,
      );
    final provider = WebDavSyncProvider(
      endpoint: httpsEndpoint,
      username: 'ops',
      password: 'secret',
      basePath: '/serlink',
      client: fakeClient,
    );

    await expectLater(
      provider.writeObject(const RemoteObjectRef('records/1.json'), [1]),
      throwsA(
        isA<SyncProviderException>().having(
          (e) => e.code,
          'code',
          'sync.provider.timeout',
        ),
      ),
    );
    expect(fakeClient.mkdirCalls, ['/serlink/records']);

    await Future.wait([
      provider.writeObject(const RemoteObjectRef('records/1.json'), [1]),
      provider.writeObject(const RemoteObjectRef('records/2.json'), [2]),
      provider.writeObject(const RemoteObjectRef('records/3.json'), [3]),
    ]);
    await provider.writeObject(const RemoteObjectRef('records/4.json'), [4]);
    await provider.writeManifest(sampleManifest());

    expect(
      fakeClient.mkdirCalls,
      ['/serlink/records', '/serlink/records', '/serlink'],
    );
  });
}

class _FakeWebDavClient implements webdav.Client {
  final Map<String, Uint8List> files = {};
  final List<String> mkdirCalls = [];
  List<webdav.File> extraDirEntries = const [];
  Object? nextError;

  void _maybeThrow() {
    final err = nextError;
    if (err != null) {
      nextError = null;
      throw err;
    }
  }

  @override
  Future<void> mkdirAll(String path, [CancelToken? cancelToken]) async {
    mkdirCalls.add(path);
    _maybeThrow();
  }

  @override
  Future<List<webdav.File>> readDir(
    String path, [
    CancelToken? cancelToken,
  ]) async {
    _maybeThrow();
    final prefix = path.endsWith('/') ? path : '$path/';
    return [
      for (final key in files.keys)
        if (key.startsWith(prefix)) webdav.File(path: key, isDir: false),
      ...extraDirEntries,
    ];
  }

  @override
  Future<List<int>> read(
    String path, {
    void Function(int count, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    _maybeThrow();
    final data = files[path];
    if (data == null) {
      throw const SyncProviderException(
        'sync.provider.not_found',
        'Not found',
        statusCode: 404,
      );
    }
    return data;
  }

  @override
  Future<void> write(
    String path,
    Uint8List data, {
    void Function(int count, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    _maybeThrow();
    files[path] = Uint8List.fromList(data);
  }

  @override
  Future<void> remove(String path, [CancelToken? cancelToken]) async {
    _maybeThrow();
    files.remove(path);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCertificate implements X509Certificate {
  _FakeCertificate({
    required this.der,
    required this.startValidity,
    required this.endValidity,
  });

  @override
  final Uint8List der;

  @override
  final DateTime startValidity;

  @override
  final DateTime endValidity;

  @override
  String get subject => 'CN=dav.example.com';

  @override
  String get issuer => 'CN=Test CA';

  @override
  String get pem => '';

  @override
  Uint8List get sha1 => Uint8List(20);
}

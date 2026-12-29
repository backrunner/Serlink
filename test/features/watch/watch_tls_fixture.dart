import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

class WatchLocalTrust extends HttpOverrides {
  WatchLocalTrust(this.trust);
  final SecurityContext trust;
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(trust);
}

Future<(SecurityContext, SecurityContext)> watchTestCertificates({
  void Function(String certificate, String privateKey)? onFiles,
}) async {
  // Generate a disposable trust root for this test zone only. Production
  // connections still use the operating system's normal trust evaluation.
  final dir = await Directory.systemTemp.createTemp('serlink-watch-tls-');
  addTearDown(() => dir.delete(recursive: true));
  final cert = '${dir.path}/cert.pem';
  final pem = '${dir.path}/test.pem';
  final config = File('${dir.path}/openssl.cnf');
  await config.writeAsString('''
[req]
distinguished_name = dn
prompt = no
x509_extensions = ext
[dn]
CN = 127.0.0.1
[ext]
subjectAltName = IP:127.0.0.1
basicConstraints = critical,CA:TRUE
keyUsage = critical,keyCertSign,cRLSign
[server]
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = IP:127.0.0.1,DNS:localhost
''');
  final result = await Process.run('/usr/bin/openssl', [
    'req',
    '-x509',
    '-nodes',
    '-newkey',
    'rsa:2048',
    '-days',
    '1',
    '-config',
    config.path,
    '-out',
    cert,
    '-keyout',
    pem,
  ]);
  expect(result.exitCode, 0);
  final request = '${dir.path}/leaf.csr';
  final leaf = '${dir.path}/leaf.pem';
  final secret = '${dir.path}/leaf.key';
  final generated = await Process.run('/usr/bin/openssl', [
    'req',
    '-new',
    '-nodes',
    '-newkey',
    'rsa:2048',
    '-subj',
    '/CN=localhost',
    '-out',
    request,
    '-keyout',
    secret,
  ]);
  expect(generated.exitCode, 0);
  final issued = await Process.run('/usr/bin/openssl', [
    'x509',
    '-req',
    '-in',
    request,
    '-CA',
    cert,
    '-CAkey',
    pem,
    '-CAcreateserial',
    '-days',
    '1',
    '-sha256',
    '-extfile',
    config.path,
    '-extensions',
    'server',
    '-out',
    leaf,
  ]);
  expect(issued.exitCode, 0);
  onFiles?.call(leaf, secret);
  final tls = SecurityContext()
    ..useCertificateChain(leaf)
    ..usePrivateKey(secret);
  return (tls, SecurityContext()..setTrustedCertificates(cert));
}

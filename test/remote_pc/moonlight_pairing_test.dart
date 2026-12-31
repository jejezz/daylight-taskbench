import 'package:daylight_taskbench/remote_pc/moonlight_pairing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const paired = '{length = 1038, bytes = 0x2d2d2d2d 2d424547 ... }';
  const empty = '{length = 0, bytes = 0x}';

  Future<bool> check(Map<String, String> prefs, String host) => pairedIn((k) async => prefs[k], host);

  test('그 PC 의 인증서가 있어야 페어링된 것이다', () async {
    Map<String, String> prefs(String cert) => {
      'hosts.size': '2',
      'hosts.1.localaddress': '192.168.0.99',
      'hosts.1.srvcert': paired,
      'hosts.2.hostname': 'MY-PC',
      'hosts.2.localaddress': '192.168.0.30',
      'hosts.2.srvcert': cert,
    };
    expect(await check(prefs(paired), '192.168.0.30'), isTrue);
    expect(await check(prefs(paired), 'my-pc'), isTrue);
    expect(await check(prefs(empty), '192.168.0.30'), isFalse);
    expect(await check(prefs(paired), '192.168.0.31'), isFalse);
  });

  test('Moonlight 를 연 적이 없으면 페어링되지 않은 것이다', () async {
    expect(await check({}, '192.168.0.30'), isFalse);
  });

  test('Windows: 레지스트리에서 그 PC 의 인증서를 찾는다', () {
    const root = r'HKEY_CURRENT_USER\Software\Moonlight Game Streaming Project\Moonlight\hosts';
    const output =
        '\r\n$root\r\n    size    REG_DWORD    0x2\r\n\r\n'
        '$root\\1\r\n    hostname    REG_SZ    OLD-PC\r\n    localaddress    REG_SZ    192.168.0.99\r\n    srvcert    REG_SZ    @ByteArray()\r\n\r\n'
        '$root\\1\\apps\\1\r\n    hostname    REG_SZ    192.168.0.77\r\n\r\n'
        '$root\\2\r\n    hostname    REG_SZ    MY-PC\r\n    localaddress    REG_SZ    192.168.0.30\r\n    manualaddress    REG_SZ    \r\n'
        '    srvcert    REG_SZ    @ByteArray(-----BEGIN CERTIFICATE-----\nMIIC\n-----END CERTIFICATE-----\n)\r\n';
    expect(pairedInRegistry(output, '192.168.0.30'), isTrue);
    expect(pairedInRegistry(output, 'my-pc'), isTrue);
    expect(pairedInRegistry(output, '192.168.0.99'), isFalse);
    expect(pairedInRegistry(output, '192.168.0.77'), isFalse);
    expect(pairedInRegistry('', '192.168.0.30'), isFalse);
  });
}

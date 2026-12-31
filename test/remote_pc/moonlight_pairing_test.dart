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
}

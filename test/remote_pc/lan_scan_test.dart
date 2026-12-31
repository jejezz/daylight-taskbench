import 'package:daylight_taskbench/remote_pc/lan_scan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ARP 표: 앞의 0 을 채우고, 답이 없던 주소는 뺀다', () {
    expect(
      parseArp('? (192.168.0.50) at fc:4e:a4:5:fb:76 on en0 ifscope [ethernet]\n'
          '? (192.168.0.51) at (incomplete) on en0 ifscope [ethernet]\n'),
      {'192.168.0.50': 'FC:4E:A4:05:FB:76'},
    );
  });

  test('게이트웨이와 컴퓨터 이름', () {
    expect(parseGateway('   route to: default\n    gateway: 192.168.0.1\n  interface: en0\n'), '192.168.0.1');
    expect(parseGateway('route: writing to routing socket: not in table'), isNull);
    expect(parseComputerName('Workgroup: WORKGROUP\nServer: MY-PC\n'), 'MY-PC');
    expect(parseComputerName(''), '');
  });

  test('찾을 주소에서 공유기와 이 컴퓨터는 뺀다', () {
    final t = scanTargets('192.168.0.1', ['192.168.0.70', '10.0.0.2']);
    expect(t, hasLength(252));
    expect(t, isNot(contains('192.168.0.1')));
    expect(t, isNot(contains('192.168.0.70')));
  });
}

import 'package:daylight_taskbench/remote_pc/lan_scan.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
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

  test('Windows 명령의 출력을 언어와 상관없이 읽는다', () {
    expect(
      parseWindowsArp(
        '\r\n인터페이스: 192.168.0.5 --- 0x7\r\n  인터넷 주소           물리적 주소           유형\r\n'
        '  192.168.0.1           88-36-6c-00-00-01     동적        \r\n  192.168.0.30          D8-BB-C1-00-00-02     동적        \r\n',
      ),
      {'192.168.0.1': normalizeMac('88:36:6c:00:00:01'), '192.168.0.30': normalizeMac('d8:bb:c1:00:00:02')},
    );
    expect(
      parseWindowsGateway(
        '활성 경로:\r\n          0.0.0.0          0.0.0.0         10.8.0.1         10.8.0.2    281\r\n'
        '          0.0.0.0          0.0.0.0      192.168.0.1      192.168.0.5     25\r\n'
        '영구 경로:\r\n          0.0.0.0          0.0.0.0      192.168.9.1     기본값\r\n',
      ),
      '192.168.0.1',
    );
    expect(parseWindowsGateway(''), isNull);
    expect(parseNetbiosName('    WORKGROUP      <00>  그룹        등록됨\r\n    MY-PC          <20>  고유        등록됨\r\n'), 'MY-PC');
    expect(parseNetbiosName('호스트를 찾을 수 없습니다.'), '');
  });
}

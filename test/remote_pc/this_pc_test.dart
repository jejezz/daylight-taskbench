import 'package:daylight_taskbench/core/check_status.dart';
import 'package:daylight_taskbench/remote_pc/pc_checkup.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
import 'package:daylight_taskbench/remote_pc/this_pc.dart';
import 'package:flutter_test/flutter_test.dart';

const _wifi = '{"ip":"192.168.0.31","mac":"AA-BB-CC-00-00-01","wired":false,"magic":"","armed":false}';
String _lan({String magic = '1', String armed = 'true'}) =>
    '{"ip":"192.168.0.30","mac":"AA-BB-CC-00-00-02","wired":true,"magic":"$magic","armed":$armed}';

ThisPc? _parse(String nics, {String fast = '0', RemotePcSettings settings = const RemotePcSettings()}) =>
    parseThisPc('{"fast":"$fast","nics":$nics}\r\n', name: 'MY-PC', settings: settings);

CheckStatus _wake(ThisPc? self) => evaluatePc(
  const RemotePcSettings(host: '192.168.0.30'),
  PcFacts(
    answering: true,
    streamPortOpen: true,
    routerAnswers: true,
    sameNetwork: true,
    routerNearby: true,
    installed: const {},
    paired: false,
    self: self,
  ),
  role: PcRole.host,
  isMac: false,
).firstWhere((c) => c.id == PcCheckId.wake).status;

void main() {
  test('유선 LAN 을 먼저 고르고, 등록한 카드가 있으면 그것을 고른다', () {
    expect(_parse('[$_wifi,${_lan()}]')!.mac, 'AA:BB:CC:00:00:02');
    expect(_parse('[$_wifi,${_lan()}]', settings: const RemotePcSettings(host: '192.168.0.31'))!.wired, isFalse);
    expect(_parse(_lan())!.ip, '192.168.0.30');
    expect(_parse('[]'), isNull);
    expect(_parse('null'), isNull);
    expect(parseThisPc('오류', name: '', settings: const RemotePcSettings()), isNull);
  });

  test('켜기 설정을 판정한다', () {
    expect(_wake(_parse(_lan())), CheckStatus.ok);
    expect(_wake(_parse(_lan(magic: '0'))), CheckStatus.fail);
    expect(_wake(_parse(_lan(armed: 'false'))), CheckStatus.fail);
    expect(_wake(_parse(_lan(), fast: '1')), CheckStatus.warn);
    expect(_wake(_parse(_lan(magic: ''))), CheckStatus.info);
    expect(_wake(_parse(_lan(armed: 'null'))), CheckStatus.info);
    expect(_wake(null), CheckStatus.info);
  });

  test('등록한 PC 가 이 컴퓨터인지 주소·MAC·이름으로 안다', () {
    final me = _parse(_lan())!;
    expect(me.isRegisteredAs(const RemotePcSettings(host: '192.168.0.30')), isTrue);
    expect(me.isRegisteredAs(const RemotePcSettings(host: 'my-pc')), isTrue);
    expect(me.isRegisteredAs(const RemotePcSettings(mac: 'AA:BB:CC:00:00:02')), isTrue);
    expect(me.isRegisteredAs(const RemotePcSettings(host: '192.168.0.99')), isFalse);
    expect(me.isRegisteredAs(const RemotePcSettings()), isFalse);
  });
}

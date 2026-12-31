import 'package:daylight_taskbench/core/check_status.dart';
import 'package:daylight_taskbench/remote_pc/pc_checkup.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const _moonlight = RemotePcSettings(host: '192.168.0.10', mac: 'AA:BB:CC:DD:EE:FF');
const _parsec = RemotePcSettings(host: '192.168.0.10', mac: 'AA:BB:CC:DD:EE:FF', app: RemoteApp.parsec);

Map<PcCheckId, CheckStatus> _run(
  RemotePcSettings s, {
  bool on = true,
  bool stream = false,
  bool router = false,
  bool? same = true,
  bool routerNearby = false,
  Set<RemoteApp> installed = const {},
  bool isMac = true,
  bool? paired = true,
}) => {
  for (final c in evaluatePc(
    s,
    PcFacts(answering: on, streamPortOpen: stream, routerAnswers: router, sameNetwork: same, routerNearby: routerNearby, installed: installed, paired: paired),
    isMac: isMac,
  ))
    c.id: c.status,
};

void main() {
  test('Moonlight 를 고르면 양쪽에 Vibepollo·Moonlight 가 꼭 필요하다', () {
    final r = _run(_moonlight);
    expect(r[PcCheckId.streamHost], CheckStatus.fail);
    expect(r[PcCheckId.moonlight], CheckStatus.fail);
    expect(r[PcCheckId.parsec], CheckStatus.info);
    expect(r.containsKey(PcCheckId.parsecHost), isFalse);
  });

  test('페어링: 안 됐으면 꼭 할 일, 모르면 직접 확인, Parsec 이면 없다', () {
    expect(_run(_moonlight)[PcCheckId.pairing], CheckStatus.ok);
    expect(_run(_moonlight, paired: false)[PcCheckId.pairing], CheckStatus.fail);
    expect(_run(_moonlight, paired: null)[PcCheckId.pairing], CheckStatus.info);
    expect(_run(_parsec, paired: false).containsKey(PcCheckId.pairing), isFalse);
  });

  test('다른 네트워크에서 Vibepollo 까지 답하면 집 밖 접속이 된 것이다', () {
    expect(_run(_moonlight, stream: true, same: false)[PcCheckId.outside], CheckStatus.ok);
    expect(_run(_moonlight, stream: true)[PcCheckId.outside], CheckStatus.info);
    expect(_run(_moonlight, on: false, same: false)[PcCheckId.outside], CheckStatus.info);
    expect(_run(_parsec, same: false).containsKey(PcCheckId.outside), isFalse);
  });

  test('PC 가 꺼져 있으면 Vibepollo 가 없다고 단정하지 않는다', () {
    expect(_run(_moonlight, on: false)[PcCheckId.streamHost], CheckStatus.info);
  });

  test('Parsec 을 고르면 Vibepollo·Moonlight 는 선택이고, PC 쪽 Parsec 은 직접 확인이다', () {
    final r = _run(_parsec, installed: {RemoteApp.parsec});
    expect(r.values, isNot(contains(CheckStatus.fail)));
    expect(r[PcCheckId.parsec], CheckStatus.ok);
    expect(r[PcCheckId.parsecHost], CheckStatus.info);
  });

  test('등록하지 않은 주소는 꼭 할 일이다', () {
    final r = _run(const RemotePcSettings(), on: false, same: null);
    expect(r[PcCheckId.host], CheckStatus.fail);
    expect(r[PcCheckId.mac], CheckStatus.fail);
    expect(r[PcCheckId.network], CheckStatus.info);
  });

  test('네트워크와 로컬 네트워크 권한', () {
    expect(_run(_moonlight, on: false, same: false)[PcCheckId.network], CheckStatus.warn);
    expect(_run(_moonlight, on: true, same: false)[PcCheckId.network], CheckStatus.ok);
    expect(_run(_moonlight, on: false)[PcCheckId.permission], CheckStatus.info);
    expect(_run(_moonlight, on: false, routerNearby: true)[PcCheckId.permission], CheckStatus.fail);
    expect(_run(_moonlight, on: false, router: true)[PcCheckId.permission], CheckStatus.ok);
    expect(_run(_moonlight, isMac: false).containsKey(PcCheckId.permission), isFalse);
    expect(looksSameNetwork('192.168.0.10', ['10.0.0.2', '192.168.0.20']), isTrue);
    expect(looksSameNetwork('192.168.0.10', ['192.168.1.20']), isFalse);
    expect(looksSameNetwork('my-pc', ['192.168.0.20']), isNull);
  });
}

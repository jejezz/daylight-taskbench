import 'package:daylight_taskbench/core/check_status.dart';
import 'package:daylight_taskbench/remote_pc/pc_checkup.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
import 'package:daylight_taskbench/remote_pc/this_pc.dart';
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
  bool elsewhere = false,
  bool? vpn,
  PcRole role = PcRole.client,
  ThisPc? self,
}) => {
  for (final c in evaluatePc(
    s,
    PcFacts(answering: on, streamPortOpen: stream, routerAnswers: router, sameNetwork: same, routerNearby: routerNearby, installed: installed, paired: paired, pairedElsewhere: elsewhere, viaVpn: vpn, self: self),
    role: role,
    isMac: isMac,
  ))
    c.id: c.status,
};

void main() {
  test('역할마다 자기 항목만 점검한다', () {
    expect(_run(_moonlight, role: PcRole.host).keys, [
      PcCheckId.host, PcCheckId.mac, PcCheckId.answering, PcCheckId.streamHost, PcCheckId.wake,
    ]);
    expect(_run(_moonlight).keys, [
      PcCheckId.host, PcCheckId.mac, PcCheckId.answering, PcCheckId.streamReach, PcCheckId.moonlight,
      PcCheckId.pairing, PcCheckId.parsec, PcCheckId.outside, PcCheckId.network, PcCheckId.permission,
    ]);
  });

  test('Moonlight 를 고르면 Vibepollo·Moonlight 가 꼭 필요하다', () {
    expect(_run(_moonlight, role: PcRole.host)[PcCheckId.streamHost], CheckStatus.fail);
    final r = _run(_moonlight);
    expect(r[PcCheckId.streamReach], CheckStatus.fail);
    expect(r[PcCheckId.moonlight], CheckStatus.fail);
    expect(r[PcCheckId.parsec], CheckStatus.info);
  });

  test('원격 PC 자신이면 등록하지 않아도 읽은 값으로 본다', () {
    const me = ThisPc(name: 'PC', ip: '192.168.0.10', mac: 'AA:BB:CC:DD:EE:FF', wired: true, magicPacket: true, deviceWake: true);
    final r = _run(const RemotePcSettings(), role: PcRole.host, self: me, on: false, stream: true);
    expect(r.values, everyElement(CheckStatus.ok));
    expect(r.containsKey(PcCheckId.answering), isFalse);
    // 자기 자신에게 접속하도록 등록한 것은 고쳐야 한다.
    expect(_run(_moonlight, self: me)[PcCheckId.host], CheckStatus.fail);
  });

  test('Moonlight 에 다른 PC 가 연결돼 있으면 주소를 의심한다', () {
    expect(_run(_moonlight, paired: false, elsewhere: true)[PcCheckId.host], CheckStatus.warn);
    expect(_run(_moonlight)[PcCheckId.host], CheckStatus.ok);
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
    // 집 안이라도 VPN 을 거쳐 답하면 이어진 것이다.
    expect(_run(_moonlight, stream: true, vpn: true)[PcCheckId.outside], CheckStatus.ok);
    expect(_run(_moonlight, vpn: true)[PcCheckId.outside], CheckStatus.info);
    expect(_run(_moonlight, on: false, same: false)[PcCheckId.outside], CheckStatus.info);
    expect(_run(_parsec, same: false).containsKey(PcCheckId.outside), isFalse);
  });

  test('PC 가 꺼져 있으면 Vibepollo 가 없다고 단정하지 않는다', () {
    expect(_run(_moonlight, on: false, role: PcRole.host)[PcCheckId.streamHost], CheckStatus.info);
    expect(_run(_moonlight, on: false).containsKey(PcCheckId.streamReach), isFalse);
  });

  test('Parsec 을 고르면 Vibepollo·Moonlight 는 선택이고, PC 쪽 Parsec 은 직접 확인이다', () {
    final r = _run(_parsec, installed: {RemoteApp.parsec});
    expect(r.values, isNot(contains(CheckStatus.fail)));
    expect(r[PcCheckId.parsec], CheckStatus.ok);
    final host = _run(_parsec, role: PcRole.host);
    expect((host[PcCheckId.streamHost], host[PcCheckId.parsecHost]), (CheckStatus.info, CheckStatus.info));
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

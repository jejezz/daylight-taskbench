// 집 네트워크에서 Windows PC 를 찾아 IP·MAC·이름을 알아낸다 (macOS).
// 같은 /24 의 주소마다 Windows 파일 공유 포트에 붙어 보고, 그때 채워진 ARP 표에서 MAC 을 읽는다.

import 'dart:io';

import 'pc_checkup.dart' show localIPv4;
import 'pc_probe.dart';
import 'remote_pc_settings.dart';

class LanDevice {
  const LanDevice({required this.ip, required this.mac, this.name = ''});

  final String ip;
  final String mac;

  /// Windows 가 알려 주는 컴퓨터 이름. 모르면 비어 있다.
  final String name;
}

class LanScan {
  const LanScan({this.router = '', this.pcs = const []});

  /// 기본 게이트웨이(보통 공유기)의 IP.
  final String router;

  /// Windows 포트가 답한 기기.
  final List<LanDevice> pcs;
}

/// `arp -an` 출력 → IP 별 MAC. 답이 없던 주소(`(incomplete)`)는 뺀다.
Map<String, String> parseArp(String output) => {
  for (final m in RegExp(r'\((\d+\.\d+\.\d+\.\d+)\) at ([0-9a-fA-F:]+) ').allMatches(output))
    // macOS 는 `a:e7`처럼 앞의 0 을 뺀다.
    m.group(1)!: ?normalizeMac(m.group(2)!.split(':').map((p) => p.padLeft(2, '0')).join(':')),
};

/// `route -n get default` 출력의 게이트웨이.
String? parseGateway(String output) => RegExp(r'gateway: (\d+\.\d+\.\d+\.\d+)').firstMatch(output)?.group(1);

/// `smbutil status` 출력의 컴퓨터 이름.
String parseComputerName(String output) =>
    RegExp(r'^Server: *(.+?) *$', multiLine: true).firstMatch(output)?.group(1) ?? '';

/// 게이트웨이가 있는 /24 에서 자신과 게이트웨이를 뺀 주소.
List<String> scanTargets(String gateway, Iterable<String> own) {
  final prefix = gateway.substring(0, gateway.lastIndexOf('.') + 1);
  return [
    for (var i = 1; i < 255; i++)
      if ('$prefix$i' != gateway && !own.contains('$prefix$i')) '$prefix$i',
  ];
}

/// 한 번에 붙어 보는 주소 수 (파일 핸들 한도에 여유를 둔다).
const _batch = 64;

/// Windows 가 기본으로 여는 포트: 파일 공유, RPC.
const _windowsPorts = [445, 135];

Future<LanScan> scanHomeNetwork() async {
  final gateway = parseGateway(await _run('/sbin/route', ['-n', 'get', 'default']));
  if (gateway == null) return const LanScan();
  final targets = scanTargets(gateway, await localIPv4());
  final found = <String>[];
  for (var i = 0; i < targets.length; i += _batch) {
    await Future.wait([
      for (final ip in targets.skip(i).take(_batch))
        Future.wait([for (final p in _windowsPorts) probePort(ip, p, timeout: const Duration(seconds: 1))]).then((open) {
          if (open.contains(true)) found.add(ip);
        }),
    ]);
  }
  final macs = parseArp(await _run('/usr/sbin/arp', ['-an']));
  final pcs = await Future.wait([
    for (final ip in found)
      if (macs[ip] case final mac?)
        _run('/usr/bin/smbutil', ['status', ip]).then((o) => LanDevice(ip: ip, mac: mac, name: parseComputerName(o))),
  ]);
  int last(LanDevice d) => int.parse(d.ip.split('.').last);
  return LanScan(router: gateway, pcs: pcs..sort((a, b) => last(a) - last(b)));
}

/// 답이 늦으면 멈추고 빈 글을 돌려준다.
Future<String> _run(String command, List<String> args) async {
  try {
    final process = await Process.start(command, args);
    final output = process.stdout.transform(systemEncoding.decoder).join();
    process.stderr.drain<void>().ignore();
    await process.exitCode.timeout(const Duration(seconds: 4), onTimeout: () {
      process.kill();
      return -1;
    });
    return await output;
  } on ProcessException {
    return '';
  }
}

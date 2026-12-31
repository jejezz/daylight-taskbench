// 집 네트워크에서 Windows PC 를 찾아 IP·MAC·이름을 알아낸다 (macOS·Windows).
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

/// Windows `arp -a` 출력 → IP 별 MAC. 글은 언어마다 달라 주소 모양만 본다.
Map<String, String> parseWindowsArp(String output) => {
  for (final m in RegExp(r'^\s+(\d+\.\d+\.\d+\.\d+)\s+((?:[0-9a-fA-F]{2}-){5}[0-9a-fA-F]{2})\s', multiLine: true).allMatches(output))
    m.group(1)!: ?normalizeMac(m.group(2)!.replaceAll('-', ':')),
};

/// Windows `route print -4 0.0.0.0` 출력에서 우선순위가 가장 높은(메트릭이 작은) 게이트웨이.
String? parseWindowsGateway(String output) {
  final routes = [
    for (final m in RegExp(r'^\s*0\.0\.0\.0\s+0\.0\.0\.0\s+(\d+\.\d+\.\d+\.\d+)\s+\S+\s+(\d+)\s*$', multiLine: true).allMatches(output))
      (gateway: m.group(1)!, metric: int.parse(m.group(2)!)),
  ]..sort((a, b) => a.metric - b.metric);
  return routes.firstOrNull?.gateway;
}

/// `nbtstat -A` 출력의 컴퓨터 이름 (파일 공유 서비스 `<20>`).
String parseNetbiosName(String output) =>
    RegExp(r'^\s*(\S.*?)\s*<20>', multiLine: true).firstMatch(output)?.group(1) ?? '';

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
  final windows = Platform.isWindows;
  final gateway = windows
      ? parseWindowsGateway(await _run('route', ['print', '-4', '0.0.0.0']))
      : parseGateway(await _run('/sbin/route', ['-n', 'get', 'default']));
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
  final macs = windows ? parseWindowsArp(await _run('arp', ['-a'])) : parseArp(await _run('/usr/sbin/arp', ['-an']));
  Future<String> nameOf(String ip) async => windows
      ? parseNetbiosName(await _run('nbtstat', ['-A', ip]))
      : parseComputerName(await _run('/usr/bin/smbutil', ['status', ip]));
  final pcs = await Future.wait([
    for (final ip in found)
      if (macs[ip] case final mac?)
        nameOf(ip).then((name) => LanDevice(ip: ip, mac: mac, name: name)),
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

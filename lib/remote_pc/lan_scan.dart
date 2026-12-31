// 집 네트워크에서 Windows PC 를 찾아 IP·MAC·이름을 알아낸다 (macOS·Windows).
// 같은 /24 와 VPN 으로 이어진 주소마다 원격 화면·Windows 포트에 붙어 보고, ARP 표나 NetBIOS 로 MAC 을 읽는다.
// VPN(WireGuard)을 켜 두면 PC 로 가는 길이 터널이라 집 안에서도 ARP 표에 나오지 않는다.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'pc_checkup.dart' show localIPv4;
import 'pc_probe.dart';
import 'remote_pc_settings.dart';

class LanDevice {
  const LanDevice({required this.ip, required this.mac, this.name = '', this.streams = false});

  final String ip;

  /// 알아내지 못했으면 비어 있다.
  final String mac;

  /// Windows 가 알려 주는 컴퓨터 이름. 모르면 비어 있다.
  final String name;

  /// 원격 화면을 보내는 프로그램(Vibepollo 등)이 답하는가. 파일 공유만 켠 리눅스·NAS 와 구분된다.
  final bool streams;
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

/// macOS `netstat -rn -f inet` 출력에서 VPN 터널로 가는 주소 하나짜리 경로 (WireGuard 의 `AllowedIPs = …/32`).
List<String> parseVpnHosts(String output) => [
  for (final m in RegExp(r'^(\d+\.\d+\.\d+\.\d+)/32\s.*\sutun\d+\s*$', multiLine: true).allMatches(output)) m.group(1)!,
];

/// NetBIOS 이름 목록 요청 (`nbtstat -A`와 같다).
final _nodeStatusRequest = Uint8List.fromList([
  0x54, 0x42, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, // 이름 하나를 묻는다
  0x20, 0x43, 0x4B, ...List.filled(30, 0x41), 0, // "*"
  0, 0x21, 0, 1, // NBSTAT, IN
]);

/// 답의 이름 목록 바로 뒤에 있는 MAC. 없거나 0 이면(리눅스 Samba) 빈 글.
String parseNodeStatusMac(Uint8List data) {
  const names = 56;
  if (data.length <= names) return '';
  final at = names + 1 + 18 * data[names];
  if (data.length < at + 6) return '';
  final mac = data.sublist(at, at + 6);
  if (mac.every((b) => b == 0)) return '';
  return mac.map((b) => b.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
}

/// PC 에 직접 물어 MAC 을 읽는다. VPN 을 거쳐도 답한다.
Future<String> _netbiosMac(String ip) async {
  final RawDatagramSocket socket;
  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  } on SocketException {
    return '';
  }
  final answer = Completer<String>();
  void finish(String mac) {
    if (!answer.isCompleted) answer.complete(mac);
  }

  final events = socket.listen((event) {
    if (event != RawSocketEvent.read) return;
    final reply = socket.receive();
    if (reply != null && reply.address.address == ip) finish(parseNodeStatusMac(reply.data));
  }, onError: (Object _) => finish(''));
  try {
    // UDP 는 잃어버릴 수 있어 두 번까지 묻는다.
    for (var i = 0; i < 2 && !answer.isCompleted; i++) {
      socket.send(_nodeStatusRequest, InternetAddress(ip), 137);
      await Future.any([answer.future, Future<void>.delayed(const Duration(seconds: 1))]);
    }
  } on SocketException {
    // 닿지 않으면 모르는 것으로 둔다.
  } finally {
    await events.cancel();
    socket.close();
  }
  finish('');
  return answer.future;
}

/// 게이트웨이가 있는 /24 에서 자신과 게이트웨이를 뺀 주소.
List<String> scanTargets(String gateway, Iterable<String> own) {
  final prefix = gateway.substring(0, gateway.lastIndexOf('.') + 1);
  return [
    for (var i = 1; i < 255; i++)
      if ('$prefix$i' != gateway && !own.contains('$prefix$i')) '$prefix$i',
  ];
}

/// 원격 화면을 보내는 PC 를 먼저, 그다음은 주소 순서.
int compareDevices(LanDevice a, LanDevice b) {
  if (a.streams != b.streams) return a.streams ? -1 : 1;
  int last(LanDevice d) => int.parse(d.ip.split('.').last);
  return last(a) - last(b);
}

/// 한 번에 붙어 보는 주소 수 (파일 핸들 한도에 여유를 둔다).
const _batch = 40;

/// 원격 화면(맨 앞)과, Windows 가 기본으로 여는 파일 공유·RPC.
const _scanPorts = [streamHostPort, 445, 135];

Future<LanScan> scanHomeNetwork() async {
  final windows = Platform.isWindows;
  final gateway = windows
      ? parseWindowsGateway(await _run('route', ['print', '-4', '0.0.0.0']))
      : parseGateway(await _run('/sbin/route', ['-n', 'get', 'default']));
  final own = await localIPv4();
  // 다른 네트워크에 있어도 VPN 으로 이어진 PC 는 찾는다.
  final vpn = windows ? const <String>[] : parseVpnHosts(await _run('/usr/sbin/netstat', ['-rn', '-f', 'inet']));
  final targets = {
    for (final ip in vpn)
      if (!own.contains(ip)) ip,
    if (gateway != null) ...scanTargets(gateway, own),
  };
  final found = <String, bool>{};
  for (var i = 0; i < targets.length; i += _batch) {
    await Future.wait([
      for (final ip in targets.skip(i).take(_batch))
        Future.wait([for (final p in _scanPorts) probePort(ip, p, timeout: const Duration(seconds: 1))]).then((open) {
          if (open.contains(true)) found[ip] = open.first == true;
        }),
    ]);
  }
  final macs = windows ? parseWindowsArp(await _run('arp', ['-a'])) : parseArp(await _run('/usr/sbin/arp', ['-an']));
  Future<String> nameOf(String ip) async => windows
      ? parseNetbiosName(await _run('nbtstat', ['-A', ip]))
      : parseComputerName(await _run('/usr/bin/smbutil', ['status', ip]));
  final pcs = await Future.wait([
    for (final MapEntry(key: ip, value: streams) in found.entries)
      () async {
        final (name, mac) = await (nameOf(ip), macs[ip] == null ? _netbiosMac(ip) : Future.value(macs[ip]!)).wait;
        return LanDevice(ip: ip, mac: mac, name: name, streams: streams);
      }(),
  ]);
  return LanScan(router: gateway ?? '', pcs: pcs..sort(compareDevices));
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

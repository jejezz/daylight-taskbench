// PC 가 켜져 있는지: 흔한 TCP 포트에 붙어 본다. 거절도 "켜져 있다"는 답이다.
// Windows 방화벽은 닫힌 포트와 ping 을 조용히 버리므로, 답이 없다고 꺼졌다고 단정하지 않는다.

import 'dart:io';

/// Moonlight 가 붙는 Sunshine 계열 서버(Vibepollo·Apollo)의 포트.
const int streamHostPort = 47989;

/// SSH, RPC, 파일 공유, 원격 데스크톱, Sunshine 계열.
const List<int> pcPorts = [22, 135, 445, 3389, streamHostPort];

/// 연결 거절 (macOS 61, Linux 111, Windows 10061 — Dart 는 Windows 에서 1225 로 준다).
const _refused = {61, 111, 10061, 1225};

bool isRefused(int? errorCode) => _refused.contains(errorCode);

/// Windows 는 거절당해도 몇 번 더 붙어 보느라 2초쯤 지나서야 알린다. 더 짧게 끊으면 거절이 "답 없음"이 된다.
final _patience = Duration(seconds: Platform.isWindows ? 4 : 2);

/// [host]의 [port]가 열려 있으면 true, 거절하면 false, 답이 없으면 null.
Future<bool?> probePort(String host, int port, {Duration? timeout}) async {
  try {
    (await Socket.connect(host, port, timeout: timeout ?? _patience)).destroy();
    return true;
  } on SocketException catch (e) {
    return isRefused(e.osError?.errorCode) ? false : null;
  }
}

/// [host]로 가는 길이 VPN 터널(WireGuard 등)인가. 알 수 없으면 null.
Future<bool?> isRoutedThroughVpn(String host) async {
  if (!Platform.isMacOS || host.isEmpty) return null;
  try {
    final r = await Process.run('/sbin/route', ['-n', 'get', host]);
    return r.exitCode == 0 ? parseThroughVpn('${r.stdout}') : null;
  } on ProcessException {
    return null;
  }
}

/// `route -n get <주소>` 출력에서 나가는 인터페이스를 본다.
bool? parseThroughVpn(String output) =>
    RegExp(r'interface: (\S+)').firstMatch(output)?.group(1)?.startsWith('utun');

/// PC 가 한 포트라도 답하는가.
Future<bool> isPcAnswering(String host) async {
  final answers = await Future.wait([for (final p in pcPorts) probePort(host, p)]);
  return answers.any((a) => a != null);
}

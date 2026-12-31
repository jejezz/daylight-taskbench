// PC 가 켜져 있는지: 흔한 TCP 포트에 붙어 본다. 거절도 "켜져 있다"는 답이다.
// Windows 방화벽은 닫힌 포트와 ping 을 조용히 버리므로, 답이 없다고 꺼졌다고 단정하지 않는다.

import 'dart:io';

/// Moonlight 가 붙는 Sunshine 계열 서버(Vibepollo·Apollo)의 포트.
const int streamHostPort = 47989;

/// SSH, RPC, 파일 공유, 원격 데스크톱, Sunshine 계열.
const List<int> pcPorts = [22, 135, 445, 3389, streamHostPort];

/// 연결 거절 (macOS 61, Linux 111, Windows 10061).
const _refused = {61, 111, 10061};

/// [host]의 [port]가 열려 있으면 true, 거절하면 false, 답이 없으면 null.
Future<bool?> probePort(String host, int port, {Duration timeout = const Duration(seconds: 2)}) async {
  try {
    (await Socket.connect(host, port, timeout: timeout)).destroy();
    return true;
  } on SocketException catch (e) {
    return _refused.contains(e.osError?.errorCode) ? false : null;
  }
}

/// PC 가 한 포트라도 답하는가.
Future<bool> isPcAnswering(String host) async {
  final answers = await Future.wait([for (final p in pcPorts) probePort(host, p)]);
  return answers.any((a) => a != null);
}

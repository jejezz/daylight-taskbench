// Wake-on-LAN: 매직 패킷(0xFF 여섯 번 + MAC 열여섯 번)을 같은 네트워크에 뿌린다.
// 방송 주소로 보내므로 PC 와 같은 네트워크에 있을 때만 닿는다 — 밖에서는 공유기 관리 화면에서 켠다.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'remote_pc_settings.dart';

const int wakePort = 9;

Uint8List magicPacket(String mac) {
  final normalized = normalizeMac(mac);
  if (normalized == null) throw FormatException('MAC', mac);
  final address = [for (final p in normalized.split(':')) int.parse(p, radix: 16)];
  return Uint8List.fromList([
    ...List.filled(6, 0xFF),
    for (var i = 0; i < 16; i++) ...address,
  ]);
}

/// [ipv4]가 속한 /24 의 방송 주소. IPv4 가 아니면 null.
String? subnetBroadcast(String ipv4) {
  final address = InternetAddress.tryParse(ipv4);
  if (address == null || address.type != InternetAddressType.IPv4) return null;
  return '${ipv4.substring(0, ipv4.lastIndexOf('.'))}.255';
}

/// 모든 네트워크 카드로 매직 패킷을 보낸다. 하나도 보내지 못하면 [SocketException].
Future<void> sendWakeOnLan(String mac, {String host = ''}) async {
  final packet = magicPacket(mac);
  final hostBroadcast = subnetBroadcast(host);
  final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
  Object? failure;
  var sent = 0;
  for (final address in [for (final i in interfaces) ...i.addresses]) {
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? events;
    try {
      socket = await RawDatagramSocket.bind(address, 0);
      socket.broadcastEnabled = true;
      // 보내기 실패가 스트림으로 오기도 한다 — 듣지 않으면 처리되지 않은 오류가 된다.
      events = socket.listen((_) {}, onError: (Object e) => failure = e);
      final targets = {'255.255.255.255', ?subnetBroadcast(address.address), ?hostBroadcast};
      // UDP 는 잃어버릴 수 있어 세 번 보낸다.
      for (var i = 0; i < 3; i++) {
        for (final target in targets) {
          try {
            if (socket.send(packet, InternetAddress(target), wakePort) == packet.length) sent++;
          } on SocketException catch (e) {
            failure = e;
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    } on SocketException catch (e) {
      failure = e;
    } finally {
      await events?.cancel();
      socket?.close();
    }
  }
  if (sent == 0) {
    throw failure is SocketException ? failure! : const SocketException('No network');
  }
}

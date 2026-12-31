// 고른 역할(원격 PC · 접속하는 PC)에 필요한 것이 갖춰졌는지 점검한다.
// 밖에서 볼 수 없는 것(PC 안의 설정, Parsec 호스트)은 통과로 치지 않고 "직접 확인"(info)으로 둔다.

import 'dart:io';

import '../core/check_status.dart';
import 'remote_pc_settings.dart';
import 'this_pc.dart';

enum PcCheckId {
  host,
  mac,
  answering,
  // 원격 PC
  streamHost,
  parsecHost,
  wake,
  // 접속하는 PC
  streamReach,
  moonlight,
  pairing,
  parsec,
  outside,
  network,
  permission,
}

class PcCheck {
  const PcCheck(this.id, this.status);

  final PcCheckId id;

  /// ok 갖춤 · fail 꼭 해야 함 · warn 지금 환경에서 제약 있음 · info 여기서는 알 수 없거나 선택 사항.
  final CheckStatus status;
}

/// 점검에 쓰는 사실. null 은 "알 수 없음".
class PcFacts {
  const PcFacts({
    required this.answering,
    required this.streamPortOpen,
    required this.routerAnswers,
    required this.sameNetwork,
    required this.routerNearby,
    required this.installed,
    required this.paired,
    this.pairedElsewhere = false,
    this.viaVpn,
    this.self,
  });

  final bool answering;
  final bool streamPortOpen;
  final bool routerAnswers;
  final bool? sameNetwork;

  /// 등록한 공유기(집 안 주소)가 이 컴퓨터와 같은 네트워크에 있어, 막히지 않았다면 답해야 한다.
  final bool routerNearby;
  final Set<RemoteApp> installed;

  /// 이 컴퓨터의 Moonlight 가 PC 와 페어링됐는가.
  final bool? paired;

  /// 등록한 주소가 아닌 다른 PC 와 페어링돼 있는가 — 주소를 잘못 등록했을 수 있다.
  final bool pairedElsewhere;

  /// PC 로 가는 길이 VPN 인가. 집 안에서도 켜 두고 쓴다.
  final bool? viaVpn;

  /// 이 컴퓨터(Windows)에서 직접 읽은 주소와 설정.
  final ThisPc? self;
}

/// [role]에 필요한 것만 점검한다.
List<PcCheck> evaluatePc(RemotePcSettings s, PcFacts f, {required PcRole role, required bool isMac}) => switch (role) {
  PcRole.host => _evaluateHost(s, f),
  PcRole.client => _evaluateClient(s, f, isMac: isMac),
};

/// 원격 PC 자신이면 직접 읽은 값으로, 아니면 등록한 PC 를 네트워크로 본다.
List<PcCheck> _evaluateHost(RemotePcSettings s, PcFacts f) {
  final self = f.self;
  final moonlight = s.app == RemoteApp.moonlight;
  final on = self != null || f.answering;
  return [
    PcCheck(PcCheckId.host, (self?.ip ?? s.host).isEmpty ? CheckStatus.fail : CheckStatus.ok),
    PcCheck(PcCheckId.mac, (self?.mac ?? s.mac).isEmpty ? CheckStatus.fail : CheckStatus.ok),
    if (self == null) PcCheck(PcCheckId.answering, on ? CheckStatus.ok : CheckStatus.info),
    PcCheck(
      PcCheckId.streamHost,
      f.streamPortOpen
          ? CheckStatus.ok
          // PC 가 꺼져 있으면 설치됐는지 알 수 없다.
          : moonlight && on
          ? CheckStatus.fail
          : CheckStatus.info,
    ),
    if (!moonlight) const PcCheck(PcCheckId.parsecHost, CheckStatus.info),
    PcCheck(PcCheckId.wake, _wake(self)),
  ];
}

List<PcCheck> _evaluateClient(RemotePcSettings s, PcFacts f, {required bool isMac}) {
  final moonlight = s.app == RemoteApp.moonlight;
  CheckStatus app(RemoteApp a) => f.installed.contains(a)
      ? CheckStatus.ok
      : s.app == a
      ? CheckStatus.fail
      : CheckStatus.info;
  final apps = [
    PcCheck(PcCheckId.moonlight, app(RemoteApp.moonlight)),
    PcCheck(PcCheckId.parsec, app(RemoteApp.parsec)),
  ];
  // 자기 자신에게는 접속할 수 없다. 다른 PC 를 등록하기 전에는 나머지를 볼 수 없다.
  if (f.self?.isRegisteredAs(s) ?? false) return [const PcCheck(PcCheckId.host, CheckStatus.fail), ...apps];
  return [
    PcCheck(
      PcCheckId.host,
      s.host.isEmpty
          ? CheckStatus.fail
          : f.pairedElsewhere
          ? CheckStatus.warn
          : CheckStatus.ok,
    ),
    PcCheck(PcCheckId.mac, s.mac.isEmpty ? CheckStatus.fail : CheckStatus.ok),
    PcCheck(PcCheckId.answering, f.answering ? CheckStatus.ok : CheckStatus.info),
    // PC 가 꺼져 있으면 알 수 없고, 켜져 있어야 한다는 것은 위 항목이 알린다.
    if (moonlight && f.answering) PcCheck(PcCheckId.streamReach, f.streamPortOpen ? CheckStatus.ok : CheckStatus.fail),
    apps.first,
    if (moonlight)
      PcCheck(
        PcCheckId.pairing,
        switch (f.paired) {
          true => CheckStatus.ok,
          false => CheckStatus.fail,
          null => CheckStatus.info,
        },
      ),
    apps.last,
    // VPN 은 집 안팎에서 같은 주소로 쓰려고 늘 켜 둔다. 터널을 거쳐 답했거나, 다른 네트워크에서 답하면 이어진 것이다.
    if (moonlight)
      PcCheck(PcCheckId.outside, f.streamPortOpen && (f.viaVpn == true || f.sameNetwork == false) ? CheckStatus.ok : CheckStatus.info),
    PcCheck(
      PcCheckId.network,
      f.answering || f.sameNetwork == true
          ? CheckStatus.ok
          : f.sameNetwork == false
          ? CheckStatus.warn
          : CheckStatus.info,
    ),
    // 권한은 물어볼 방법이 없다. 하나라도 답했으면 허용된 것이고, 늘 켜져 있는 공유기까지 답이 없으면 막힌 것으로 본다.
    if (isMac)
      PcCheck(
        PcCheckId.permission,
        f.answering || f.routerAnswers
            ? CheckStatus.ok
            : f.routerNearby
            ? CheckStatus.fail
            : CheckStatus.info,
      ),
  ];
}

/// 켜기 설정은 PC 안에서만 읽을 수 있다. BIOS 설정은 거기서도 볼 수 없다.
CheckStatus _wake(ThisPc? self) {
  if (self == null) return CheckStatus.info;
  final problems = self.wakeProblems;
  if (problems.contains(WakeProblem.magicPacket) || problems.contains(WakeProblem.deviceWake)) return CheckStatus.fail;
  if (problems.isNotEmpty) return CheckStatus.warn;
  return self.magicPacket == null || self.deviceWake == null ? CheckStatus.info : CheckStatus.ok;
}

/// [host]가 이 컴퓨터와 같은 집 네트워크로 보이는가 (IPv4 앞 세 자리). 이름으로 적었으면 null.
bool? looksSameNetwork(String host, Iterable<String> localAddresses) {
  final ip = InternetAddress.tryParse(host);
  if (ip == null || ip.type != InternetAddressType.IPv4) return null;
  String prefix(String a) => a.substring(0, a.lastIndexOf('.') + 1);
  return localAddresses.any((a) => prefix(a) == prefix(host));
}

Future<List<String>> localIPv4() async {
  try {
    return [
      for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4))
        for (final a in i.addresses) a.address,
    ];
  } on SocketException {
    return const [];
  }
}

/// 이 컴퓨터에 앱을 설치하는 명령.
String installCommand(RemoteApp app, {required bool isMac}) => switch ((app, isMac)) {
  (RemoteApp.moonlight, true) => 'brew install --cask moonlight',
  (RemoteApp.parsec, true) => 'brew install --cask parsec',
  (RemoteApp.moonlight, false) => 'winget install -e --id MoonlightGameStreamingProject.Moonlight',
  (RemoteApp.parsec, false) => parsecHostCommand,
};

/// macOS 시스템 설정의 로컬 네트워크 권한 화면.
final localNetworkSettings = Uri.parse('x-apple.systempreferences:com.apple.preference.security?Privacy_LocalNetwork');

const parsecHostCommand = 'winget install -e --id Parsec.Parsec';

Uri downloadPage(RemoteApp app) => switch (app) {
  RemoteApp.moonlight => Uri.https('moonlight-stream.org'),
  RemoteApp.parsec => Uri.https('parsec.app', '/downloads'),
};

/// PIN 을 적는 Vibepollo 화면. 새 웹 화면에는 이 주소가 없고 Devices → Pair a device 에 있다.
Uri pinPage(String host) => Uri(scheme: 'https', host: host, port: 47990, path: '/clients');

final vibepolloDownload = Uri.https('github.com', '/Nonary/Vibepollo/releases/latest');

final wireGuardDownload = Uri.https('www.wireguard.com', '/install/');

/// 원격 PC 의 PowerShell 에 붙여 넣는 점검. 읽기만 하고 아무것도 바꾸지 않는다.
/// 화면 설명과 짝이 되는 이름은 Windows 설정 화면의 영어 이름을 그대로 쓴다.
const windowsCheckScript = r'''
& {
  function Row($ok, $name, $detail) {
    $mark = if ($null -eq $ok) { '[ ?? ]' } elseif ($ok) { '[ OK ]' } else { '[ !! ]' }
    Write-Host "$mark ${name}: $detail"
  }
  $os = Get-CimInstance Win32_OperatingSystem
  Row ([Environment]::Is64BitOperatingSystem -and [int]$os.BuildNumber -ge 10240) 'Windows 10/11 64-bit' "$($os.Caption) $($os.BuildNumber)"
  Row $null 'Graphics' ((Get-CimInstance Win32_VideoController).Name -join ', ')
  $armed = @(powercfg /devicequery wake_armed)
  foreach ($nic in @(Get-NetAdapter -Physical | Where-Object { $_.Status -eq 'Up' })) {
    $ip = (Get-NetIPAddress -InterfaceIndex $nic.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress -join ', '
    Row ($nic.MediaType -eq '802.3') "Wired LAN ($($nic.Name))" "IP $ip / MAC $($nic.MacAddress -replace '-', ':')"
    $magic = $nic | Get-NetAdapterAdvancedProperty -RegistryKeyword '*WakeOnMagicPacket' -ErrorAction SilentlyContinue
    $magicOk = if ($magic) { "$($magic.RegistryValue)" -eq '1' } else { $null }
    Row $magicOk '  Wake on Magic Packet' "$($magic.DisplayValue)"
    $canWake = $armed -contains $nic.InterfaceDescription
    Row $canWake '  Allow this device to wake the computer' "$canWake"
  }
  $fast = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction SilentlyContinue).HiberbootEnabled
  Row ($fast -ne 1) 'Fast Startup is off' "HiberbootEnabled=$fast"
  $stream = [bool](Get-NetTCPConnection -State Listen -LocalPort 47989 -ErrorAction SilentlyContinue)
  Row $stream 'Vibepollo is running (port 47989)' "$stream"
  $parsec = [bool](Get-Process parsecd -ErrorAction SilentlyContinue)
  Row $parsec 'Parsec is running' "$parsec"
}
''';

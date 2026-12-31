// 이 컴퓨터가 원격 PC(Windows) 자신일 때: 주소·MAC 과 WOL 설정을 직접 읽는다. 아무것도 바꾸지 않는다.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'remote_pc_settings.dart';

/// 켜기를 막을 수 있는 것.
enum WakeProblem { magicPacket, deviceWake, wireless, fastStartup }

class ThisPc {
  const ThisPc({
    required this.name,
    required this.ip,
    required this.mac,
    required this.wired,
    this.magicPacket,
    this.deviceWake,
    this.fastStartup,
  });

  final String name;
  final String ip;
  final String mac;
  final bool wired;

  /// 네트워크 카드가 매직 패킷에 깨어나는가. null 은 읽지 못한 것.
  final bool? magicPacket;

  /// 네트워크 카드가 컴퓨터를 깨우도록 허용돼 있는가.
  final bool? deviceWake;
  final bool? fastStartup;

  /// 등록한 PC 가 이 컴퓨터인가.
  bool isRegisteredAs(RemotePcSettings s) =>
      s.mac.isNotEmpty && s.mac == mac || s.host.isNotEmpty && (s.host == ip || s.host.toLowerCase() == name.toLowerCase());

  List<WakeProblem> get wakeProblems => [
    if (magicPacket == false) WakeProblem.magicPacket,
    if (deviceWake == false) WakeProblem.deviceWake,
    if (!wired) WakeProblem.wireless,
    if (fastStartup == true) WakeProblem.fastStartup,
  ];
}

/// 글이 아니라 값만 내보내 Windows 언어와 상관없이 읽는다.
const _script = r'''
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$armed = @(powercfg /devicequery wake_armed | ForEach-Object { "$_".Trim() })
$armedKnown = $LASTEXITCODE -eq 0
$fast = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power').HiberbootEnabled
$nics = @(foreach ($nic in @(Get-NetAdapter -Physical | Where-Object { $_.Status -eq 'Up' })) {
  $magic = $nic | Get-NetAdapterAdvancedProperty -RegistryKeyword '*WakeOnMagicPacket'
  $ip = Get-NetIPAddress -InterfaceIndex $nic.ifIndex -AddressFamily IPv4 | Select-Object -First 1
  [pscustomobject]@{
    ip = "$($ip.IPAddress)"
    mac = "$($nic.MacAddress)"
    wired = "$($nic.MediaType)" -eq '802.3'
    magic = "$($magic.RegistryValue)"
    armed = $(if ($armedKnown) { $armed -contains $nic.InterfaceDescription } else { $null })
  }
})
ConvertTo-Json -Compress -Depth 3 -InputObject @{ fast = "$fast"; nics = $nics }
''';

/// Windows 가 아니거나 읽지 못하면 null.
Future<ThisPc?> readThisPc(RemotePcSettings settings) async {
  if (!Platform.isWindows) return null;
  try {
    // 따옴표와 줄바꿈이 깨지지 않게 UTF-16LE base64 로 넘긴다.
    final bytes = ByteData(_script.length * 2);
    for (final (i, unit) in _script.codeUnits.indexed) {
      bytes.setUint16(i * 2, unit, Endian.little);
    }
    final process = await Process.start('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-EncodedCommand',
      base64Encode(bytes.buffer.asUint8List()),
    ]);
    final output = process.stdout.transform(systemEncoding.decoder).join();
    process.stderr.drain<void>().ignore();
    await process.exitCode.timeout(const Duration(seconds: 20), onTimeout: () {
      process.kill();
      return -1;
    });
    return parseThisPc(await output, name: Platform.localHostname, settings: settings);
  } on Exception {
    return null;
  }
}

/// 등록한 PC 와 맞는 네트워크 카드를 고르고, 없으면 유선을 먼저 고른다.
ThisPc? parseThisPc(String output, {required String name, required RemotePcSettings settings}) {
  final Object? json;
  try {
    json = jsonDecode(output.trim());
  } on FormatException {
    return null;
  }
  if (json is! Map<String, Object?>) return null;
  bool? flag(Object? value) => switch ('$value') { '1' => true, '0' => false, _ => null };
  final nics = switch (json['nics']) { final List<Object?> l => l, final Map<String, Object?> m => [m], _ => const [] };
  final pcs = [
    for (final nic in nics)
      if (nic is Map<String, Object?>)
        if (normalizeMac('${nic['mac']}') case final mac?)
          ThisPc(
            name: name,
            ip: switch (nic['ip']) { final String s => s, _ => '' },
            mac: mac,
            wired: nic['wired'] == true,
            magicPacket: flag(nic['magic']),
            deviceWake: switch (nic['armed']) { final bool b => b, _ => null },
            fastStartup: flag(json['fast']),
          ),
  ];
  return pcs.where((p) => p.mac == settings.mac || p.ip.isNotEmpty && p.ip == settings.host).firstOrNull ??
      pcs.where((p) => p.wired && p.ip.isNotEmpty).firstOrNull ??
      pcs.where((p) => p.ip.isNotEmpty).firstOrNull;
}

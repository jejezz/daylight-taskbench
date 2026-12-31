// 이 컴퓨터의 Moonlight 가 PC 와 페어링(PIN 연결)됐는지 본다 (macOS·Windows).
// 페어링하면 Moonlight 설정에 그 PC 의 인증서가 저장된다. 값의 길이만 보고 내용은 쓰지 않는다.

import 'dart:io';

import 'remote_pc_settings.dart';

const _domain = 'com.moonlight-stream.Moonlight';

/// 주소가 적히는 자리. 직접 추가했는지, 자동으로 찾았는지에 따라 다르다.
const _addressKeys = ['localaddress', 'manualaddress', 'remoteaddress', 'hostname'];

/// Moonlight 설정에서 키 하나를 읽는다. 없으면 null.
typedef PreferenceReader = Future<String?> Function(String key);

/// [host]와 페어링됐으면 true, 아니면 false, 이 OS 에서 알 수 없으면 null.
/// PC 쪽에서 연결을 해제한 것은 여기서 알 수 없다.
Future<bool?> isMoonlightPaired(String host) async {
  if (host.isEmpty) return null;
  if (Platform.isMacOS) return pairedIn(_readPreference, host);
  if (!Platform.isWindows) return null;
  try {
    final r = await Process.run('reg', ['query', _registryHosts, '/s']);
    // 키가 없으면 실패한다 — Moonlight 에 PC 를 등록한 적이 없다.
    return r.exitCode == 0 && pairedInRegistry('${r.stdout}', host);
  } on ProcessException {
    return null;
  }
}

/// PC 목록만 읽는다. 바로 위 키에는 이 컴퓨터의 개인 키가 있다.
const _registryHosts = r'HKCU\Software\Moonlight Game Streaming Project\Moonlight\hosts';

/// `reg query … /s` 출력에서 [host]의 인증서가 있는지 본다.
bool pairedInRegistry(String output, String host) => _registryEntries(output).any(
  (e) => _certified(e) && _addressKeys.any((k) => e[k]?.toLowerCase() == host.toLowerCase()),
);

/// `hosts\1`처럼 PC 하나마다의 값. 인증서는 여러 줄에 걸쳐 나와 첫 줄만 담긴다.
List<Map<String, String>> _registryEntries(String output) {
  final entries = <Map<String, String>>[];
  var inHost = false;
  for (final line in output.split(RegExp(r'\r?\n'))) {
    if (line.startsWith('HKEY_')) {
      // `hosts\1`만 PC 이고, 그 아래 `hosts\1\apps\…`는 앱 목록이다.
      inHost = RegExp(r'\\hosts\\\d+\s*$', caseSensitive: false).hasMatch(line);
      if (inHost) entries.add({});
      continue;
    }
    if (!inHost) continue;
    final value = RegExp(r'^\s+(\S+)\s+REG_\w+\s+(.*?)\s*$').firstMatch(line);
    if (value != null) entries.last[value.group(1)!.toLowerCase()] = value.group(2)!;
  }
  return entries;
}

bool _certified(Map<String, String> entry) => entry['srvcert']?.contains('BEGIN CERTIFICATE') ?? false;

/// Moonlight 에 페어링돼 있는 PC. 등록한 주소가 틀렸을 때 바꿀 후보가 된다.
class MoonlightPc {
  const MoonlightPc({required this.name, required this.address, this.mac = ''});

  final String name;
  final String address;

  /// 읽지 못하면 비어 있다 (Windows).
  final String mac;
}

Future<List<MoonlightPc>> readMoonlightPcs() async {
  if (Platform.isMacOS) return moonlightPcsIn(_readPreference);
  if (!Platform.isWindows) return const [];
  try {
    final r = await Process.run('reg', ['query', _registryHosts, '/s']);
    return r.exitCode == 0 ? moonlightPcsInRegistry('${r.stdout}') : const [];
  } on ProcessException {
    return const [];
  }
}

List<MoonlightPc> moonlightPcsInRegistry(String output) => [
  for (final e in _registryEntries(output))
    if (_certified(e)) ?_pcOf(e['hostname'], e['localaddress'], e['manualaddress'], null),
];

Future<List<MoonlightPc>> moonlightPcsIn(PreferenceReader read) async {
  final count = int.tryParse(await read('hosts.size') ?? '') ?? 0;
  final pcs = await Future.wait([
    for (var i = 1; i <= count; i++)
      Future.wait([
        for (final k in const ['hostname', 'localaddress', 'manualaddress', 'mac', 'srvcert']) read('hosts.$i.$k'),
      ]).then((v) => _hasData(v[4]) ? _pcOf(v[0], v[1], v[2], v[3]) : null),
  ]);
  return pcs.nonNulls.toList();
}

/// 외부 주소(remoteaddress)는 집 안에서 쓸 PC 주소가 아니라 쓰지 않는다.
MoonlightPc? _pcOf(String? name, String? local, String? manual, String? mac) {
  final address = [local, manual].nonNulls.where((a) => a.isNotEmpty && isValidHost(a)).firstOrNull;
  if (address == null) return null;
  // `{length = 6, bytes = 0x1c697a4a803e}`
  final hex = RegExp(r'bytes = 0x([0-9a-fA-F]{12})\b').firstMatch(mac ?? '')?.group(1);
  return MoonlightPc(name: name ?? '', address: address, mac: hex == null ? '' : normalizeMac(hex) ?? '');
}

/// `defaults`는 데이터를 `{length = 1038, bytes = …}`로 보인다. 페어링 전에는 길이가 0 이다.
bool _hasData(String? value) => RegExp(r'length = [1-9]').hasMatch(value ?? '');

Future<bool> pairedIn(PreferenceReader read, String host) async {
  final count = int.tryParse(await read('hosts.size') ?? '') ?? 0;
  final results = await Future.wait([for (var i = 1; i <= count; i++) _entryPaired(read, i, host.toLowerCase())]);
  return results.contains(true);
}

Future<bool> _entryPaired(PreferenceReader read, int i, String host) async {
  final addresses = await Future.wait([for (final k in _addressKeys) read('hosts.$i.$k')]);
  if (!addresses.any((a) => a?.toLowerCase() == host)) return false;
  return _hasData(await read('hosts.$i.srvcert'));
}

Future<String?> _readPreference(String key) async {
  try {
    final r = await Process.run('/usr/bin/defaults', ['read', _domain, key]);
    return r.exitCode == 0 ? '${r.stdout}'.trim() : null;
  } on ProcessException {
    return null;
  }
}

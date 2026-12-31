// 이 컴퓨터의 Moonlight 가 PC 와 페어링(PIN 연결)됐는지 본다 (macOS).
// 페어링하면 Moonlight 설정에 그 PC 의 인증서가 저장된다. 값의 길이만 보고 내용은 쓰지 않는다.

import 'dart:io';

const _domain = 'com.moonlight-stream.Moonlight';

/// 주소가 적히는 자리. 직접 추가했는지, 자동으로 찾았는지에 따라 다르다.
const _addressKeys = ['localaddress', 'manualaddress', 'remoteaddress', 'hostname'];

/// Moonlight 설정에서 키 하나를 읽는다. 없으면 null.
typedef PreferenceReader = Future<String?> Function(String key);

/// [host]와 페어링됐으면 true, 아니면 false, 이 OS 에서 알 수 없으면 null.
/// PC 쪽에서 연결을 해제한 것은 여기서 알 수 없다.
Future<bool?> isMoonlightPaired(String host) async =>
    Platform.isMacOS && host.isNotEmpty ? pairedIn(_readPreference, host) : null;

Future<bool> pairedIn(PreferenceReader read, String host) async {
  final count = int.tryParse(await read('hosts.size') ?? '') ?? 0;
  final results = await Future.wait([for (var i = 1; i <= count; i++) _entryPaired(read, i, host.toLowerCase())]);
  return results.contains(true);
}

Future<bool> _entryPaired(PreferenceReader read, int i, String host) async {
  final addresses = await Future.wait([for (final k in _addressKeys) read('hosts.$i.$k')]);
  if (!addresses.any((a) => a?.toLowerCase() == host)) return false;
  // `defaults`는 데이터를 `{length = 1038, bytes = …}`로 보인다. 페어링 전에는 길이가 0 이다.
  return RegExp(r'length = [1-9]').hasMatch(await read('hosts.$i.srvcert') ?? '');
}

Future<String?> _readPreference(String key) async {
  try {
    final r = await Process.run('/usr/bin/defaults', ['read', _domain, key]);
    return r.exitCode == 0 ? '${r.stdout}'.trim() : null;
  } on ProcessException {
    return null;
  }
}

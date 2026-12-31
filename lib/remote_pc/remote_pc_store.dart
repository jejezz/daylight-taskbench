// 원격 PC 설정 파일. 공용 설정(shared_preferences)과 따로 둔다.
// Windows 의 shared_preferences 는 창마다 시작할 때 읽은 내용으로 파일 전체를 다시 써서,
// Taskbench 를 여러 개 띄우면 다른 창에서 등록한 값이 지워진다.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../app_identity.dart';
import 'remote_pc_settings.dart';

/// 공용 설정과 같은 폴더의 `remote_pc.json`.
File remotePcFile({Map<String, String>? environment, bool? windows}) {
  final env = environment ?? Platform.environment;
  if (windows ?? Platform.isWindows) {
    final data = env['APPDATA'] ?? p.windows.join(env['USERPROFILE'] ?? '', 'AppData', 'Roaming');
    // windows/runner/Runner.rc 의 CompanyName·ProductName.
    return File(p.windows.join(data, AppIdentity.copyrightHolder, AppIdentity.displayName, 'remote_pc.json'));
  }
  // macOS Debug 빌드는 식별자가 달라 설정도 따로다.
  const id = 'art.zoomon.daylighttaskbench${kDebugMode ? '.dev' : ''}';
  return File(p.posix.join(env['HOME'] ?? '', 'Library', 'Application Support', id, 'remote_pc.json'));
}

/// 설정과, 사용자가 믿기로 한 자체 서명 인증서를 저장한다. 쓸 때마다 파일을 다시 읽어 바꾼 것만 합친다.
class RemotePcStore {
  /// [legacy]는 파일이 아직 없을 때 값을 옮겨 올 예전 자리.
  RemotePcStore(this.file, {SharedPreferences? legacy}) {
    if (legacy != null) _migrate(legacy);
  }

  /// 예전 자리의 키.
  static const settingsKey = 'remote_pc';
  static const certificatesKey = 'remote_pc_certificates';

  final File file;

  /// 파일이 없거나 깨졌으면 기본값, 지금 읽을 수 없으면 null.
  RemotePcSettings? load() {
    try {
      return RemotePcSettings.fromJson(_map(_read()['settings']));
    } on FileSystemException {
      return null;
    }
  }

  /// [was]에서 [value]로 바뀐 칸만 파일에 쓰고, 다른 창이 바꾼 칸까지 합친 결과를 돌려준다.
  /// 쓰지 못하면 [FileSystemException].
  RemotePcSettings save(RemotePcSettings value, {RemotePcSettings was = const RemotePcSettings()}) {
    final all = _read();
    final before = was.toJson();
    final merged = {
      ..._map(all['settings']),
      for (final MapEntry(:key, value: v) in value.toJson().entries)
        if (v != before[key]) key: v,
    };
    _write({...all, 'settings': merged});
    return RemotePcSettings.fromJson(merged);
  }

  /// [address](`host:port`)에서 믿기로 한 인증서(base64 DER). 없으면 null.
  String? certificateOf(String address) {
    try {
      return switch (_map(_read()['certificates'])[address]) { final String s => s, _ => null };
    } on FileSystemException {
      return null;
    }
  }

  void trustCertificate(String address, String certificate) {
    try {
      final all = _read();
      _write({...all, 'certificates': {..._map(all['certificates']), address: certificate}});
    } on FileSystemException {
      // 기억하지 못하면 다음에 다시 묻는다.
    }
  }

  /// 옮긴 뒤에도 예전 값은 그대로 둔다. 파일이 있으면 다시 읽지 않는다.
  void _migrate(SharedPreferences legacy) {
    final settings = _decode(legacy.getString(settingsKey) ?? '');
    final certificates = _decode(legacy.getString(certificatesKey) ?? '');
    if (settings.isEmpty && certificates.isEmpty) return;
    try {
      if (!file.existsSync()) _write({'settings': settings, 'certificates': certificates});
    } on FileSystemException {
      // 다음에 열 때 다시 옮긴다.
    }
  }

  Map<String, Object?> _read() {
    if (!file.existsSync()) return {};
    return _decode(utf8.decode(file.readAsBytesSync(), allowMalformed: true));
  }

  /// 다른 창이 반쯤 쓴 파일을 읽지 않게, 옆에 다 쓴 뒤 바꿔 넣는다.
  void _write(Map<String, Object?> value) {
    file.parent.createSync(recursive: true);
    final temp = File('${file.path}.$pid.tmp');
    try {
      temp.writeAsStringSync(jsonEncode(value), flush: true);
      temp.renameSync(file.path);
    } on FileSystemException {
      if (temp.existsSync()) temp.deleteSync();
      rethrow;
    }
  }

  static Map<String, Object?> _decode(String text) {
    try {
      return _map(jsonDecode(text));
    } on FormatException {
      return {};
    }
  }

  static Map<String, Object?> _map(Object? value) => value is Map<String, Object?> ? value : {};
}

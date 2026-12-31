// "원격 PC" 한 대의 주소와 접속 방법. 비밀번호는 저장하지 않는다 — 공유기·PC 로그인은 웹 화면에서 직접 한다.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 원격 화면을 보는 앱.
enum RemoteApp {
  moonlight('Moonlight'),
  parsec('Parsec');

  const RemoteApp(this.label);

  final String label;
}

class RemotePcSettings {
  const RemotePcSettings({
    this.host = '',
    this.wanHost = '',
    this.mac = '',
    this.routerLan = '',
    this.routerWan = '',
    this.app = RemoteApp.moonlight,
    this.connectWhenOn = true,
  });

  /// PC 의 IP 또는 이름. 상태 확인과 접속에 쓴다.
  final String host;

  /// 집 밖에서 접속할 주소 (공유기의 외부 IP 나 DDNS). 공유기가 Moonlight 포트를 PC 로 넘겨야 한다.
  final String wanHost;

  /// WOL 에 쓰는 MAC 주소 (`AA:BB:CC:DD:EE:FF`).
  final String mac;

  /// 공유기 관리 화면: 집 안 주소와 밖에서 쓰는 주소.
  final String routerLan;
  final String routerWan;

  final RemoteApp app;

  /// 켜기를 누른 뒤 PC 가 켜지면 [app]으로 바로 접속한다.
  final bool connectWhenOn;

  bool get isEmpty => host.isEmpty && wanHost.isEmpty && mac.isEmpty && routerLan.isEmpty && routerWan.isEmpty;

  RemotePcSettings copyWith({String? host, String? mac, bool? connectWhenOn}) => RemotePcSettings(
    host: host ?? this.host,
    wanHost: wanHost,
    mac: mac ?? this.mac,
    routerLan: routerLan,
    routerWan: routerWan,
    app: app,
    connectWhenOn: connectWhenOn ?? this.connectWhenOn,
  );

  Map<String, Object> toJson() => {
    'host': host,
    'wanHost': wanHost,
    'mac': mac,
    'routerLan': routerLan,
    'routerWan': routerWan,
    'app': app.name,
    'connectWhenOn': connectWhenOn,
  };

  factory RemotePcSettings.fromJson(Map<String, Object?> json) {
    String text(String key) => switch (json[key]) { final String s => s, _ => '' };
    return RemotePcSettings(
      host: text('host'),
      wanHost: text('wanHost'),
      mac: text('mac'),
      routerLan: text('routerLan'),
      routerWan: text('routerWan'),
      app: RemoteApp.values.asNameMap()[json['app']] ?? RemoteApp.moonlight,
      connectWhenOn: json['connectWhenOn'] != false,
    );
  }
}

/// 설정과, 사용자가 믿기로 한 자체 서명 인증서를 저장한다.
class RemotePcStore {
  RemotePcStore(this._prefs);

  static const settingsKey = 'remote_pc';
  static const certificatesKey = 'remote_pc_certificates';

  final SharedPreferences _prefs;

  RemotePcSettings load() => RemotePcSettings.fromJson(_read(settingsKey));

  Future<void> save(RemotePcSettings value) => _prefs.setString(settingsKey, jsonEncode(value.toJson()));

  /// [address](`host:port`)에서 믿기로 한 인증서(base64 DER). 없으면 null.
  String? certificateOf(String address) => switch (_read(certificatesKey)[address]) { final String s => s, _ => null };

  Future<void> trustCertificate(String address, String certificate) =>
      _prefs.setString(certificatesKey, jsonEncode({..._read(certificatesKey), address: certificate}));

  Map<String, Object?> _read(String key) {
    try {
      return switch (jsonDecode(_prefs.getString(key) ?? '{}')) { final Map<String, Object?> m => m, _ => {} };
    } on FormatException {
      return {};
    }
  }
}

/// `AA-BB-…`, `aabb…`처럼 적은 MAC 을 `AA:BB:CC:DD:EE:FF`로 맞춘다. MAC 이 아니면 null.
String? normalizeMac(String input) {
  final hex = input.replaceAll(RegExp(r'[\s:.\-]'), '').toUpperCase();
  if (!RegExp(r'^[0-9A-F]{12}$').hasMatch(hex)) return null;
  return [for (var i = 0; i < 12; i += 2) hex.substring(i, i + 2)].join(':');
}

/// 주소 칸에 적은 글을 웹 주소로 바꾼다. `192.168.0.1`처럼 앞이 없으면 http 로 본다. 웹 주소가 아니면 null.
Uri? parseWebAddress(String input) {
  final text = input.trim();
  if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
  final uri = Uri.tryParse(text.contains('://') ? text : 'http://$text');
  if (uri == null || uri.host.isEmpty || !(uri.isScheme('http') || uri.isScheme('https'))) return null;
  return uri;
}

/// PC 의 IP·이름으로 쓸 수 있는 글인가 (주소 앞뒤에 다른 것이 붙으면 안 된다).
bool isValidHost(String input) => RegExp(r'^[A-Za-z0-9]([A-Za-z0-9.\-]*[A-Za-z0-9])?$').hasMatch(input);

/// Vibepollo 의 브라우저 원격 화면. 새 웹 화면은 이 주소를 `/stream`으로 넘기고, 예전 화면은 그대로 쓴다.
Uri browserStreamUri(String host) => Uri(scheme: 'https', host: host, port: 47990, path: '/webrtc');

// Moonlight·Parsec 을 띄운다. 계정·PIN 연결은 그 앱에서 한 번 해 둔 것을 쓴다.

import 'dart:io';

import 'remote_pc_settings.dart';

/// Sunshine 계열이 기본으로 만들어 두는, 바탕 화면 전체를 보내는 항목.
const _desktopEntry = 'Desktop';

/// macOS 의 `open` 인자. Moonlight 는 주소를 알면 바로 바탕 화면으로 붙는다.
List<String> macOpenArguments(RemoteApp app, String host) => switch (app) {
  // 이미 떠 있는 Moonlight 에는 인자가 전달되지 않으므로 새로 띄운다(-n).
  RemoteApp.moonlight when host.isNotEmpty => ['-n', '-a', 'Moonlight', '--args', 'stream', host, _desktopEntry],
  _ => ['-a', app.label],
};

/// 앱을 띄웠으면 true, 설치돼 있지 않으면 false.
Future<bool> launchRemoteApp(RemoteApp app, String host) async {
  try {
    if (Platform.isMacOS) {
      return (await Process.run('/usr/bin/open', macOpenArguments(app, host))).exitCode == 0;
    }
    if (Platform.isWindows) {
      final programs = Platform.environment['ProgramFiles'] ?? r'C:\Program Files';
      final exe = switch (app) {
        RemoteApp.moonlight => '$programs\\Moonlight Game Streaming\\Moonlight.exe',
        RemoteApp.parsec => '$programs\\Parsec\\parsecd.exe',
      };
      if (!File(exe).existsSync()) return false;
      final stream = app == RemoteApp.moonlight && host.isNotEmpty;
      await Process.start(exe, stream ? ['stream', host, _desktopEntry] : const [], mode: ProcessStartMode.detached);
      return true;
    }
  } on ProcessException {
    return false;
  }
  return false;
}

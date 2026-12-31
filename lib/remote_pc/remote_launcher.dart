// Moonlight·Parsec 을 띄운다. 계정·PIN 연결은 그 앱에서 한 번 해 둔 것을 쓴다.

import 'dart:io';

import 'remote_pc_settings.dart';

/// Sunshine 계열이 기본으로 만들어 두는, 바탕 화면 전체를 보내는 항목.
const _desktopEntry = 'Desktop';

/// macOS 의 `open` 인자. Moonlight 는 주소를 알면 바로 바탕 화면으로 붙는다.
List<String> macOpenArguments(RemoteApp app, String host) => switch (app) {
  // 인자가 확실히 전달되게 새로 띄운다(-n). 떠 있는 것이 없을 때만 부른다 — 둘이 되면 화면이 엉킨다.
  RemoteApp.moonlight when host.isNotEmpty => ['-n', '-a', 'Moonlight', '--args', 'stream', host, _desktopEntry],
  _ => ['-a', app.label],
};

/// Windows 에서 앱이 설치되는 자리. Parsec 은 "나만 사용"으로 설치하면 사용자 폴더에 들어간다.
List<String> windowsExeCandidates(RemoteApp app, Map<String, String> env) {
  final programs = {env['ProgramFiles'] ?? r'C:\Program Files', ?env['ProgramW6432'], ?env['ProgramFiles(x86)']};
  return switch (app) {
    RemoteApp.moonlight => [for (final p in programs) '$p\\Moonlight Game Streaming\\Moonlight.exe'],
    RemoteApp.parsec => [
      for (final p in [...programs, ?env['APPDATA']]) '$p\\Parsec\\parsecd.exe',
    ],
  };
}

/// 설치된 실행 파일. 없으면 null.
Future<String?> findWindowsExe(RemoteApp app) async {
  for (final path in windowsExeCandidates(app, Platform.environment)) {
    if (await File(path).exists()) return path;
  }
  return null;
}

Future<bool> isMoonlightRunning() async {
  try {
    if (Platform.isWindows) {
      final list = await Process.run('tasklist', ['/NH', '/FI', 'IMAGENAME eq Moonlight.exe']);
      return '${list.stdout}'.contains('Moonlight.exe');
    }
    return (await Process.run('/usr/bin/pgrep', ['-x', 'Moonlight'])).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

/// 이 컴퓨터에 설치돼 있는가. macOS 는 응용 프로그램 폴더를 보고, 없으면 Spotlight 로 찾는다.
Future<bool> isRemoteAppInstalled(RemoteApp app) async {
  if (Platform.isWindows) return await findWindowsExe(app) != null;
  if (!Platform.isMacOS) return false;
  final name = '${app.label}.app';
  for (final dir in ['/Applications', '${Platform.environment['HOME']}/Applications']) {
    if (await Directory('$dir/$name').exists()) return true;
  }
  try {
    final found = await Process.run('/usr/bin/mdfind', ['kMDItemFSName == "$name"']);
    // 연결된 설치 이미지(/Volumes) 안의 것은 설치된 것이 아니다.
    return '${found.stdout}'.split('\n').any((p) => p.isNotEmpty && !p.startsWith('/Volumes/'));
  } on ProcessException {
    return false;
  }
}

/// 앱을 띄웠으면 true, 설치돼 있지 않으면 false.
Future<bool> launchRemoteApp(RemoteApp app, String host) async {
  try {
    if (Platform.isMacOS) {
      return (await Process.run('/usr/bin/open', macOpenArguments(app, host))).exitCode == 0;
    }
    if (Platform.isWindows) {
      final exe = await findWindowsExe(app);
      if (exe == null) return false;
      // 인자 없이 여는 것은 앞으로 가져오는 뜻인데, Windows 에서는 하나 더 뜬다.
      if (app == RemoteApp.moonlight && host.isEmpty && await isMoonlightRunning()) return true;
      final stream = app == RemoteApp.moonlight && host.isNotEmpty;
      await Process.start(exe, stream ? ['stream', host, _desktopEntry] : const [], mode: ProcessStartMode.detached);
      return true;
    }
  } on ProcessException {
    return false;
  }
  return false;
}

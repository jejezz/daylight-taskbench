// 앱의 터미널 패널이 없을 때(저장소를 열기 전) OS 의 터미널 창에서 명령을 돌린다.
// [command]는 앱이 만든 고정 설치 명령만 넘긴다 (core/tool_install.dart) — 따옴표를 따로 처리하지 않는다.

import 'dart:io';

/// 새 터미널 창에서 [command]를 돌린다. 창을 띄우지 못하면 false.
Future<bool> runInSystemTerminal(String command) async {
  try {
    if (Platform.isWindows) {
      // `start`의 첫 빈 인자는 창 제목. `/k`는 명령이 끝나도 창을 남긴다.
      await Process.start('cmd.exe', ['/c', 'start', '', 'cmd.exe', '/k', command], mode: ProcessStartMode.detached);
      return true;
    }
    final r = await Process.run('osascript', [
      '-e',
      'tell application "Terminal" to do script "$command"',
      '-e',
      'tell application "Terminal" to activate',
    ]);
    return r.exitCode == 0;
  } on ProcessException {
    return false;
  }
}

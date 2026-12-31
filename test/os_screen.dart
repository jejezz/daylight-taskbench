/// 테스트의 OS 표시. 해당하지 않는 OS에서는 실행 전에 건너뛴다.
///
/// `test()`·`group()`은 `skip: macOnly`, `testWidgets()`는 `skip: macOnlyWidget`을 쓴다.
library;

import 'dart:io';

/// macOS의 동작을 확인하는 테스트 — 경로 `/usr`, 종료 코드 127, Xcode 등.
final String? macOnly = Platform.isMacOS ? null : 'macOS 전용';
final bool macOnlyWidget = !Platform.isMacOS;

/// Windows의 동작을 확인하는 테스트.
final String? windowsOnly = Platform.isWindows ? null : 'Windows 전용';

/// 임시 폴더 지우기. Windows는 git이나 파일 감시가 잠시 잡고 있으면 지우지 못하므로 몇 번 다시 하고,
/// 그래도 안 되면 남겨 둔다 (OS 임시 폴더).
void deleteTemp(Directory dir) {
  for (var i = 0; i < 5; i++) {
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
      return;
    } on FileSystemException {
      sleep(const Duration(milliseconds: 200));
    }
  }
}

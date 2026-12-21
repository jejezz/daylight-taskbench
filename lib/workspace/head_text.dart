// 파일의 커밋된(HEAD) 글 (PLAN.md 단계 20): 에디터의 변경 표시 기준. 에디터는 Git 을 모르므로 셸이 이것을 꽂아 준다 (§1.13).

import 'dart:io';

import '../core/command_runner.dart';

/// [path]의 HEAD 글. Git 저장소가 아니거나 커밋되지 않은 파일·git 이 없으면 null.
/// 그 파일의 폴더에서 `HEAD:./이름`으로 읽어서 저장소 루트를 몰라도 된다. 파일을 열 때마다 돌아서 기록에는 남기지 않는다.
Future<String?> headTextOf(CommandRunner runner, String path) async {
  final file = File(path);
  final name = file.uri.pathSegments.last;
  try {
    final r = await runner.run(['git', 'show', 'HEAD:./$name'], workingDirectory: file.parent.path, quiet: true);
    return r.ok ? r.stdout : null;
  } on Object {
    return null;
  }
}

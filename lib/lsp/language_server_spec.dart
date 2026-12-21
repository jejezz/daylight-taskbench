// 어떤 언어 서버를 어떻게 띄울지 (PLAN.md 단계 21, 결정 28). 칸(runner)이 내놓고 셸이 모아 [LspManager]에 준다 —
// 에디터도 칸도 서로를 모른다 (§1.13).

import 'dart:io';

class LanguageServerSpec {
  const LanguageServerSpec({
    required this.id,
    required this.label,
    required this.languageIdByExtension,
    required this.command,
    this.rootFor,
    this.installHint,
    this.initializationOptions,
    this.resolve,
  });

  /// 'dart', 'csharp'. 같은 [id]·같은 루트에는 서버 하나.
  final String id;

  /// 화면에 보일 이름 ('Dart', 'C#').
  final String label;

  /// 파일 확장자(점 포함, 소문자) → LSP languageId. 이 확장자의 파일을 이 서버가 맡는다.
  final Map<String, String> languageIdByExtension;

  /// 실행할 명령 (첫 항목이 실행 파일).
  final List<String> command;

  /// 이 파일을 맡을 서버의 루트 폴더. 없으면 저장소 루트.
  final String Function(String filePath, String workspaceRoot)? rootFor;

  /// 실행 파일이 없을 때 보일 설치 안내 (명령 한 줄).
  final String? installHint;

  final Object? initializationOptions;

  /// 실행할 명령을 그 자리에서 고른다 (설치된 판에 따라 서버가 다를 때 — TypeScript 7 은 `tsc --lsp`).
  /// [locate]는 PATH·도구 경로에서 실행 파일의 전체 경로를 찾는다. 고를 수 없으면 null (서버 없음).
  /// 없으면 [command]·[initializationOptions] 그대로.
  final LanguageServerLaunch? Function(String root, String? Function(String name) locate)? resolve;

  /// [root]에서 띄울 명령. 첫 항목은 전체 경로. 실행 파일이 없으면 null.
  LanguageServerLaunch? launchFor(String root, String? Function(String name) locate) {
    final r = resolve;
    if (r != null) return r(root, locate);
    final exe = locate(command.first);
    if (exe == null) return null;
    return LanguageServerLaunch([exe, ...command.skip(1)], initializationOptions);
  }

  /// [path]의 languageId. 맡지 않는 파일이면 null.
  String? languageIdOf(String path) {
    final lower = path.toLowerCase();
    final dot = lower.lastIndexOf('.');
    if (dot < 0) return null;
    return languageIdByExtension[lower.substring(dot)];
  }
}

/// 실제로 띄울 명령과 initialize 에 실을 값.
class LanguageServerLaunch {
  const LanguageServerLaunch(this.command, [this.initializationOptions]);

  final List<String> command;
  final Object? initializationOptions;
}

/// [dir]에서 위로 [stopAt]까지 올라가며 [test]가 맞는 첫 폴더.
String? findUp(String dir, String stopAt, bool Function(Directory d) test) {
  var d = Directory(dir);
  final stop = stopAt.replaceAll('\\', '/');
  while (true) {
    if (test(d)) return d.path;
    if (d.path.replaceAll('\\', '/') == stop) return null;
    final parent = d.parent;
    if (parent.path == d.path) return null;
    d = parent;
  }
}

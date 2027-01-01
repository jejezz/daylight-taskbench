// 베타 빌드 다시 쓰기 (docs/RELEASE_WIZARD.md §2): 같은 커밋·같은 명령으로 만든 빌드 결과가 그대로 남아 있으면
// 몇 분 걸리는 빌드를 건너뛴다. 무엇으로 만들었는지는 `build/beta/last_build.json` 에 적는다 — `flutter clean` 이면 함께 지워진다.

import 'dart:convert';
import 'dart:io';

class BetaBuild {
  const BetaBuild({required this.commit, required this.args, required this.artifact, required this.print, this.signed = false});

  final String commit;

  /// 빌드 명령 그대로.
  final List<String> args;

  /// 빌드 결과 (앱 폴더나 APK).
  final String artifact;

  /// 만든 직후 [fingerprint]의 값. 다른 빌드가 덮어썼으면 달라진다.
  final String print;

  /// Developer ID로 서명된 채 남아 있다 — 서명을 건너뛰려면 새로 빌드해야 한다.
  final bool signed;

  Map<String, Object> _toJson() => {'commit': commit, 'args': args, 'artifact': artifact, 'print': print, 'signed': signed};

  static BetaBuild? _fromJson(Object? j) => switch (j) {
    {
      'commit': final String commit,
      'args': final List<dynamic> args,
      'artifact': final String artifact,
      'print': final String print,
      'signed': final bool signed,
    } =>
      BetaBuild(commit: commit, args: [for (final a in args) '$a'], artifact: artifact, print: print, signed: signed),
    _ => null,
  };
}

/// 파일 이름·크기·고친 시각을 모은 값. 없으면 null.
Future<String?> fingerprint(String path) async {
  try {
    final type = await FileSystemEntity.type(path);
    if (type == FileSystemEntityType.notFound) return null;
    final files = type == FileSystemEntityType.directory
        ? [
            await for (final e in Directory(path).list(recursive: true, followLinks: false))
              if (e is File) e,
          ]
        : [File(path)];
    files.sort((a, b) => a.path.compareTo(b.path));
    var hash = 0x811c9dc5;
    for (final f in files) {
      final s = await f.stat();
      for (final c in '${f.path}|${s.size}|${s.modified.microsecondsSinceEpoch}'.codeUnits) {
        hash = ((hash ^ c) * 0x01000193) & 0xffffffff;
      }
    }
    return '${files.length}:${hash.toRadixString(16)}';
  } on FileSystemException {
    return null;
  }
}

File _file(String projectDir) => File('$projectDir/build/beta/last_build.json');

Future<List<BetaBuild>> _read(String projectDir) async {
  try {
    final list = jsonDecode(await _file(projectDir).readAsString()) as List<dynamic>;
    return [for (final j in list) ?BetaBuild._fromJson(j)];
  } on Object {
    return const [];
  }
}

/// [commit]으로 만든 뒤 손대지 않은 빌드들.
Future<List<BetaBuild>> readBetaBuilds(String projectDir, {required String commit}) async => [
  for (final b in await _read(projectDir))
    if (b.commit == commit && await fingerprint(b.artifact) == b.print) b,
];

/// 방금 만든 빌드를 적는다. 같은 결과 자리의 옛 기록은 바꾼다. 적지 못하면 다음에 새로 빌드할 뿐이다.
Future<void> writeBetaBuild(
  String projectDir, {
  required String commit,
  required List<String> args,
  required String artifact,
  required bool signed,
}) async {
  final print = await fingerprint(artifact);
  if (print == null) return;
  final next = [
    for (final b in await _read(projectDir))
      if (b.artifact != artifact) b,
    BetaBuild(commit: commit, args: args, artifact: artifact, print: print, signed: signed),
  ];
  try {
    final f = _file(projectDir);
    await f.parent.create(recursive: true);
    await f.writeAsString(jsonEncode([for (final b in next) b._toJson()]));
  } on FileSystemException {
    // 기록은 편의일 뿐이다.
  }
}

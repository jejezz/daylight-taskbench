// 탐색기의 파일 작업: 복사·이동·이름 바꾸기·삭제·새 폴더. 화면(대화상자·메뉴)과 나눠 두어 따로 시험한다.
// 모든 함수는 예외를 던지지 않고 [FileOpResult]로 결과를 알린다.

import 'dart:io';

import 'package:path/path.dart' as p;

enum FileOpStatus {
  ok,

  /// 목적지에 같은 이름이 이미 있다. [FileOpResult.path]가 그 경로.
  exists,

  /// 이름이 올바르지 않다 (빈 이름·쓸 수 없는 글자·경로 구분자).
  invalid,

  /// 폴더를 자기 자신이나 그 안으로 복사·이동하려 했다.
  intoSelf,

  /// 원본이 없다.
  missing,

  /// 제자리로의 이동처럼 할 일이 없다.
  nothing,
  failed,
}

class FileOpResult {
  const FileOpResult(this.status, {this.path, this.error});

  final FileOpStatus status;

  /// 만든(또는 충돌한) 경로.
  final String? path;
  final String? error;

  bool get ok => status == FileOpStatus.ok;
}

/// 목적지에 같은 이름이 있을 때 어떻게 할지.
enum ConflictAction {
  /// 아무것도 하지 않고 [FileOpStatus.exists] 로 알린다.
  fail,

  /// 있던 것을 지우고 덮어쓴다.
  replace,

  /// "이름 복사본", "이름 복사본 2" 처럼 겹치지 않는 이름으로 둘 다 둔다.
  keepBoth,
}

const _badNameChars = ['<', '>', ':', '"', '|', '?', '*', '/', r'\'];

/// 파일·폴더 이름(경로가 아니다)으로 쓸 수 있는가.
bool isValidEntryName(String name) {
  final n = name.trim();
  if (n.isEmpty || n == '.' || n == '..') return false;
  if (n != name.trimRight() || name.endsWith('.')) return false; // Windows 는 끝의 점·공백을 없앤다
  return !_badNameChars.any(n.contains) && !n.codeUnits.any((c) => c < 32);
}

bool _exists(String path) =>
    FileSystemEntity.typeSync(path, followLinks: false) != FileSystemEntityType.notFound;

bool _isDir(String path) =>
    FileSystemEntity.typeSync(path, followLinks: false) == FileSystemEntityType.directory;

bool _same(String a, String b) =>
    Platform.isWindows ? p.equals(a.toLowerCase(), b.toLowerCase()) : p.equals(a, b);

/// [dir] 아래에서 [name]과 겹치지 않는 이름. 이미 있으면 확장자 앞에 " 복사본", " 복사본 2" … 를 붙인다.
String uniqueName(String dir, String name, {String suffix = 'copy'}) {
  if (!_exists(p.join(dir, name))) return name;
  final ext = _isDir(p.join(dir, name)) ? '' : p.extension(name);
  final stem = ext.isEmpty ? name : name.substring(0, name.length - ext.length);
  for (var i = 1;; i++) {
    final candidate = '$stem ${i == 1 ? suffix : '$suffix $i'}$ext';
    if (!_exists(p.join(dir, candidate))) return candidate;
  }
}

/// [child]가 [parent]와 같거나 그 안에 있는가 (폴더를 자기 안으로 복사·이동하는지 가리는 데 쓴다).
bool isSameOrWithin(String parent, String child) {
  String n(String x) => Platform.isWindows ? x.toLowerCase() : x;
  return _same(parent, child) || p.isWithin(n(parent), n(child));
}

/// [source] 파일·폴더를 [destDir] 안으로 복사하거나([move] 가 false) 옮긴다. 목적지 이름은 원본 이름 그대로
/// (충돌하면 [onExists]에 따른다). 같은 폴더로 옮기면 [FileOpStatus.nothing].
Future<FileOpResult> transfer({
  required String source,
  required String destDir,
  required bool move,
  ConflictAction onExists = ConflictAction.fail,
}) async {
  try {
    final type = FileSystemEntity.typeSync(source, followLinks: false);
    if (type == FileSystemEntityType.notFound) {
      return const FileOpResult(FileOpStatus.missing);
    }
    final isDir = type == FileSystemEntityType.directory;
    if (isDir && isSameOrWithin(source, destDir)) {
      return FileOpResult(FileOpStatus.intoSelf, path: source);
    }
    final name = p.basename(source);
    final sameFolder = _same(p.dirname(source), destDir);
    if (sameFolder && move) return FileOpResult(FileOpStatus.nothing, path: source);

    var target = p.join(destDir, name);
    if (sameFolder) {
      // 같은 폴더에 붙여넣는 복사: 충돌 질문 없이 "복사본"으로 둔다.
      target = p.join(destDir, uniqueName(destDir, name));
    } else if (_exists(target)) {
      switch (onExists) {
        case ConflictAction.fail:
          return FileOpResult(FileOpStatus.exists, path: target);
        case ConflictAction.keepBoth:
          target = p.join(destDir, uniqueName(destDir, name));
        case ConflictAction.replace:
          await _deleteAny(target);
      }
    }
    await Directory(destDir).create(recursive: true);
    if (move) {
      await _move(source, target, isDir);
    } else {
      await _copy(source, target, isDir);
    }
    return FileOpResult(FileOpStatus.ok, path: target);
  } on FileSystemException catch (e) {
    return FileOpResult(FileOpStatus.failed, error: e.message);
  }
}

Future<void> _move(String source, String target, bool isDir) async {
  try {
    if (isDir) {
      await Directory(source).rename(target);
    } else {
      await File(source).rename(target);
    }
  } on FileSystemException {
    // 다른 드라이브로는 이름 바꾸기가 되지 않는다 — 복사한 뒤 원본을 지운다.
    await _copy(source, target, isDir);
    await _deleteAny(source);
  }
}

Future<void> _copy(String source, String target, bool isDir) async {
  if (!isDir) {
    await File(source).copy(target);
    return;
  }
  await Directory(target).create();
  await for (final e in Directory(source).list(followLinks: false)) {
    final to = p.join(target, p.basename(e.path));
    if (e is Directory) {
      await _copy(e.path, to, true);
    } else if (e is Link) {
      await Link(to).create(await e.target());
    } else {
      await File(e.path).copy(to);
    }
  }
}

Future<void> _deleteAny(String path) async {
  switch (FileSystemEntity.typeSync(path, followLinks: false)) {
    case FileSystemEntityType.directory:
      await Directory(path).delete(recursive: true);
    case FileSystemEntityType.link:
      await Link(path).delete();
    case FileSystemEntityType.notFound:
      break;
    default:
      await File(path).delete();
  }
}

/// 이름 바꾸기. [newName]은 이름만 (경로 구분자 불가). 이미 있으면 덮어쓰지 않고 [FileOpStatus.exists].
/// 대소문자만 바꾸는 이름 변경은 허용한다.
Future<FileOpResult> renameEntry(String path, String newName) async {
  final name = newName.trim();
  if (!isValidEntryName(name)) return const FileOpResult(FileOpStatus.invalid);
  try {
    final type = FileSystemEntity.typeSync(path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return const FileOpResult(FileOpStatus.missing);
    if (name == p.basename(path)) return FileOpResult(FileOpStatus.nothing, path: path);
    final target = p.join(p.dirname(path), name);
    final caseOnly = _same(path, target);
    if (!caseOnly && _exists(target)) return FileOpResult(FileOpStatus.exists, path: target);
    switch (type) {
      case FileSystemEntityType.directory:
        await Directory(path).rename(target);
      case FileSystemEntityType.link:
        await Link(path).rename(target);
      default:
        await File(path).rename(target);
    }
    return FileOpResult(FileOpStatus.ok, path: target);
  } on FileSystemException catch (e) {
    return FileOpResult(FileOpStatus.failed, error: e.message);
  }
}

/// 영구 삭제 (폴더는 안의 것까지). 휴지통 이동이 안 될 때의 대안이다.
Future<FileOpResult> deleteEntry(String path) async {
  try {
    if (!_exists(path)) return const FileOpResult(FileOpStatus.missing);
    await _deleteAny(path);
    return FileOpResult(FileOpStatus.ok, path: path);
  } on FileSystemException catch (e) {
    return FileOpResult(FileOpStatus.failed, error: e.message);
  }
}

/// [dir] 아래에 [name] 폴더를 만든다 (하위 경로 `a/b` 도 허용, [rootDir] 밖으로 나가는 경로는 거부).
Future<FileOpResult> createFolder({
  required String rootDir,
  required String dir,
  required String name,
}) async {
  final input = name.trim().replaceAll(r'\', '/');
  final parts = input.split('/');
  if (input.isEmpty || p.isAbsolute(input) || input.startsWith('/') || !parts.every(isValidEntryName)) {
    return const FileOpResult(FileOpStatus.invalid);
  }
  final target = p.normalize(p.join(dir, input));
  if (!p.isWithin(rootDir, target)) return const FileOpResult(FileOpStatus.invalid);
  try {
    if (_exists(target)) return FileOpResult(FileOpStatus.exists, path: target);
    await Directory(target).create(recursive: true);
    return FileOpResult(FileOpStatus.ok, path: target);
  } on FileSystemException catch (e) {
    return FileOpResult(FileOpStatus.failed, error: e.message);
  }
}

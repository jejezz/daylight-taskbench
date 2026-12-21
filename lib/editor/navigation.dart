// 정의로 이동·짝 파일 (PLAN.md 단계 20). 커서 자리의 글을 보고 갈 곳을 찾는다:
// 1. 러너별 규칙 — Dart import, Gradle 버전 카탈로그(`libs.…` → libs.versions.toml), Android 리소스(`R.string.x`·`@layout/x`).
// 2. 그 밖에는 커서 밑 낱말과 같은 이름의 선언 — 지금 파일 먼저, 없으면 프로젝트 색인(XAML 의 `{StaticResource Key}`·`x:Class`도 여기서).
// 정규식 색인이라 같은 이름이 여러 곳이면 여러 곳을 돌려준다 (화면이 고르게 한다). LSP(묶음 D)가 들어오면 그쪽이 먼저다.

import 'dart:convert';
import 'dart:io';

import 'file_language.dart';
import 'symbol_index.dart';
import 'symbols.dart';

/// 갈 곳 하나. [line]·[column]은 1부터.
class NavTarget {
  const NavTarget(this.path, this.line, this.column, {this.label = '', this.kind});

  /// 절대 경로.
  final String path;
  final int line;
  final int column;

  /// 목록에 보일 이름 (심볼 이름, 키 이름 등).
  final String label;
  final SymbolKind? kind;

  @override
  bool operator ==(Object other) =>
      other is NavTarget && other.path == path && other.line == line && other.column == column;

  @override
  int get hashCode => Object.hash(path, line, column);

  @override
  String toString() => 'NavTarget($path:$line:$column $label)';
}

String get _sep => Platform.pathSeparator;

String _dirOf(String path) {
  final i = path.lastIndexOf(RegExp(r'[/\\]'));
  return i < 0 ? '.' : path.substring(0, i);
}

String _join(String a, String rel) => '$a$_sep${rel.replaceAll('/', _sep)}';

/// `a/./b/../c` 를 정리한다 (구분자는 그대로).
String _normalize(String path) {
  final abs = path.startsWith('/') || path.startsWith('\\');
  final drive = RegExp(r'^[A-Za-z]:').firstMatch(path)?.group(0);
  final parts = <String>[];
  for (final p in path.substring(drive?.length ?? 0).split(RegExp(r'[/\\]'))) {
    if (p.isEmpty || p == '.') continue;
    if (p == '..' && parts.isNotEmpty) {
      parts.removeLast();
    } else {
      parts.add(p);
    }
  }
  return '${drive ?? ''}${abs || drive != null ? _sep : ''}${parts.join(_sep)}';
}

/// 커서 자리의 낱말 (식별자 글자). 없으면 null.
String? wordAt(String line, int offset) {
  bool isWord(int i) => i >= 0 && i < line.length && RegExp(r'[\w$]').hasMatch(line[i]);
  var start = offset.clamp(0, line.length);
  var end = start;
  if (!isWord(start) && isWord(start - 1)) start--;
  if (!isWord(start)) return null;
  while (isWord(start - 1)) {
    start--;
  }
  end = start;
  while (isWord(end)) {
    end++;
  }
  return line.substring(start, end);
}

/// 정의를 찾는다. [path]는 지금 파일, [text]는 지금 글, [lineIndex]·[offset]은 0부터의 커서 자리.
/// [root]가 있으면 [projectSymbols]로 프로젝트 전체에서도 찾는다. [exists]는 테스트용.
Future<List<NavTarget>> findDefinitions({
  required String path,
  required String text,
  required int lineIndex,
  required int offset,
  String? root,
  Future<List<IndexedSymbol>> Function()? projectSymbols,
  bool Function(String path)? exists,
}) async {
  final has = exists ?? (p) => File(p).existsSync();
  final lines = text.split('\n');
  if (lineIndex < 0 || lineIndex >= lines.length) return const [];
  var line = lines[lineIndex];
  if (line.endsWith('\r')) line = line.substring(0, line.length - 1);

  final import = _dartImport(path, line, root, has);
  if (import != null) return [import];

  final catalog = _versionCatalog(path, line, offset, root, has);
  if (catalog != null) return catalog;

  final android = _androidResourceRef(line, offset);
  if (android != null && root != null && projectSymbols != null) {
    return _androidResource(android.$1, android.$2, root, await projectSymbols());
  }

  final word = wordAt(line, offset);
  if (word == null) return const [];
  final language = FileLanguage.of(path).id;
  final own = [
    for (final s in extractSymbols(text, language))
      if (s.name == word && s.kind != SymbolKind.heading)
        NavTarget(path, s.line, s.column, label: s.name, kind: s.kind),
  ];
  // 지금 줄의 선언 자신은 뒤로 (다른 곳에 정의가 있으면 그쪽이 먼저).
  final elsewhere = own.where((t) => t.line != lineIndex + 1).toList();
  if (elsewhere.isNotEmpty) return elsewhere;
  if (root == null || projectSymbols == null) return own;

  final all = await projectSymbols();
  final ownKey = _key(path);
  final found = <NavTarget>[];
  final sameLanguage = <NavTarget>[];
  for (final s in all) {
    if (s.symbol.name != word) continue;
    final abs = _join(root, s.path);
    if (_key(abs) == ownKey) continue; // 지금 파일은 위에서 지금 글로 보았다
    final t = NavTarget(abs, s.symbol.line, s.symbol.column, label: s.symbol.name, kind: s.symbol.kind);
    found.add(t);
    if (FileLanguage.of(s.path).id == language) sameLanguage.add(t);
  }
  // XAML 에서 찾으면 C# 이 정의일 수 있어서 같은 언어가 없으면 전부.
  final result = sameLanguage.isNotEmpty ? sameLanguage : found;
  // 타입 선언이 있으면 그것만 (같은 이름의 생성자·필드보다).
  final types = result.where((t) => t.kind == SymbolKind.type).toList();
  final picked = types.isNotEmpty ? types : result;
  return picked.isEmpty ? own : picked;
}

String _key(String path) {
  final p = path.replaceAll('\\', '/');
  return Platform.isWindows ? p.toLowerCase() : p;
}

// --- Dart import -------------------------------------------------------------

final _importLine = RegExp(r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''');

NavTarget? _dartImport(String path, String line, String? root, bool Function(String) has) {
  if (!path.endsWith('.dart')) return null;
  final m = _importLine.firstMatch(line);
  if (m == null) return null;
  final uri = m.group(1)!;
  String? target;
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:')) {
    target = resolvePackageUri(uri, path, root, has);
  } else {
    target = _normalize(_join(_dirOf(path), uri));
  }
  if (target == null || !has(target)) return null;
  return NavTarget(target, 1, 1, label: uri);
}

/// `package:이름/경로.dart` 를 파일 경로로. 지금 패키지면 그 `lib/`, 아니면 `.dart_tool/package_config.json`을 본다.
String? resolvePackageUri(String uri, String from, String? root, bool Function(String) has) {
  final rest = uri.substring('package:'.length);
  final slash = rest.indexOf('/');
  if (slash < 0) return null;
  final name = rest.substring(0, slash);
  final file = rest.substring(slash + 1);
  final project = _nearestUp(_dirOf(from), root, (d) => has(_join(d, 'pubspec.yaml')));
  if (project == null) return null;
  try {
    final pubspec = File(_join(project, 'pubspec.yaml')).readAsStringSync();
    final own = RegExp(r'^name:\s*([\w]+)', multiLine: true).firstMatch(pubspec)?.group(1);
    if (own == name) return _join(project, 'lib/$file');
    final config = File(_join(project, '.dart_tool/package_config.json'));
    if (!config.existsSync()) return null;
    final json = jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;
    for (final p in (json['packages'] as List).cast<Map<String, dynamic>>()) {
      if (p['name'] != name) continue;
      final base = Uri.file(_join(project, '.dart_tool/'));
      var pkgRoot = base.resolve(p['rootUri'] as String);
      if (!pkgRoot.path.endsWith('/')) pkgRoot = pkgRoot.replace(path: '${pkgRoot.path}/');
      final pkgUri = (p['packageUri'] as String?) ?? 'lib/';
      return pkgRoot.resolve(pkgUri).resolve(file).toFilePath();
    }
  } on Object {
    return null;
  }
  return null;
}

/// [dir]에서 위로 [stopAt]까지 올라가며 [test]가 맞는 첫 폴더. [stopAt]이 없으면 끝까지.
String? _nearestUp(String dir, String? stopAt, bool Function(String dir) test) {
  var d = dir;
  final stop = stopAt == null ? null : _key(stopAt);
  while (true) {
    if (test(d)) return d;
    if (stop != null && _key(d) == stop) return null;
    final parent = _dirOf(d);
    if (parent == d || parent.isEmpty || parent == '.') return null;
    d = parent;
  }
}

// --- Gradle 버전 카탈로그 ------------------------------------------------------

final _libsRef = RegExp(r'\blibs\.([A-Za-z_][\w]*(?:\.[A-Za-z_][\w]*)*)');

List<NavTarget>? _versionCatalog(String path, String line, int offset, String? root, bool Function(String) has) {
  if (!path.endsWith('.gradle') && !path.endsWith('.gradle.kts')) return null;
  RegExpMatch? hit;
  for (final m in _libsRef.allMatches(line)) {
    if (offset >= m.start && offset <= m.end) hit = m;
  }
  if (hit == null) return null;
  var parts = hit.group(1)!.split('.');
  while (parts.isNotEmpty && (parts.last == 'get' || parts.last == 'asProvider')) {
    parts = parts.sublist(0, parts.length - 1);
  }
  var section = 'libraries';
  if (parts.length > 1 && const {'plugins', 'versions', 'bundles'}.contains(parts.first)) {
    section = parts.first;
    parts = parts.sublist(1);
  }
  final alias = parts.join('.');
  final catalogDir = _nearestUp(_dirOf(path), root, (d) => has(_join(d, 'gradle/libs.versions.toml')));
  if (catalogDir == null) return const [];
  final catalog = _join(catalogDir, 'gradle/libs.versions.toml');
  final String text;
  try {
    text = File(catalog).readAsStringSync();
  } on Object {
    return const [];
  }
  final t = findCatalogEntry(text, section, alias);
  if (t == null) return [NavTarget(catalog, 1, 1, label: alias)];
  return [NavTarget(catalog, t.$1, t.$2, label: alias)];
}

/// 카탈로그 글에서 [section]의 [alias] 줄·칸 (1부터). 별칭은 `-`·`_`·`.`을 같게 본다 (Gradle 의 접근자 규칙).
(int, int)? findCatalogEntry(String toml, String section, String alias) {
  String norm(String s) => s.replaceAll(RegExp(r'[-_.]'), '.').toLowerCase();
  final want = norm(alias);
  for (final s in extractSymbols(toml, 'ini')) {
    if (s.kind == SymbolKind.key && s.container == section && norm(s.name) == want) return (s.line, s.column);
  }
  return null;
}

// --- Android 리소스 -----------------------------------------------------------

final _rRef = RegExp(r'\bR\.(\w+)\.(\w+)');
final _atRef = RegExp(r'@(?:[\w.]+:)?(\w+)/([\w.]+)');

/// 커서 자리의 리소스 참조 (종류, 이름).
(String, String)? _androidResourceRef(String line, int offset) {
  for (final re in [_rRef, _atRef]) {
    for (final m in re.allMatches(line)) {
      if (offset >= m.start && offset <= m.end) {
        final type = m.group(1)!;
        if (type == 'android') continue;
        return (type, m.group(2)!.replaceAll('.', '_'));
      }
    }
  }
  return null;
}

const _fileResourceTypes = {
  'layout', 'drawable', 'mipmap', 'menu', 'xml', 'raw', 'anim', 'animator', 'navigation', 'font', 'color', 'transition',
};

List<NavTarget> _androidResource(String type, String name, String root, List<IndexedSymbol> symbols) {
  final out = <NavTarget>[];
  // 값 리소스(`<string name="x">`·`android:id="@+id/x"`)는 색인의 resource 심볼에서.
  for (final s in symbols) {
    if (s.symbol.kind != SymbolKind.resource || s.symbol.name.replaceAll('.', '_') != name) continue;
    final inValues = RegExp(r'(^|/)res/values[^/]*/').hasMatch(s.path);
    final inLayouts = RegExp(r'(^|/)res/(layout|menu|navigation)[^/]*/').hasMatch(s.path);
    if ((type == 'id' && inLayouts) || (type != 'id' && inValues)) {
      out.add(NavTarget(_join(root, s.path), s.symbol.line, s.symbol.column, label: '$type/$name', kind: s.symbol.kind));
    }
  }
  if (_fileResourceTypes.contains(type)) {
    // 파일 리소스(`res/layout/x.xml`·`res/drawable-hdpi/x.png`)는 색인에 든 파일 목록에서. 그림 파일은 색인에 없어서 디스크를 본다.
    final seen = <String>{};
    for (final s in symbols) {
      final m = RegExp('(^|/)res/$type(-[^/]+)?/$name\\.[^/]+\$').firstMatch(s.path);
      if (m != null && seen.add(s.path)) out.add(NavTarget(_join(root, s.path), 1, 1, label: '$type/$name'));
    }
    if (out.isEmpty) out.addAll(_resourceFilesOnDisk(root, type, name));
  }
  return out;
}

/// 색인에 없는(심볼이 없는·그림) 리소스 파일을 디스크에서 찾는다. `res` 폴더는 몇 개 안 되므로 그것만 훑는다.
List<NavTarget> _resourceFilesOnDisk(String root, String type, String name) {
  final out = <NavTarget>[];
  void walk(Directory dir, int depth) {
    if (depth > 8) return;
    List<FileSystemEntity> entries;
    try {
      entries = dir.listSync(followLinks: false);
    } on FileSystemException {
      return;
    }
    for (final e in entries) {
      if (e is! Directory) continue;
      final base = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (const {'.git', 'build', '.gradle', 'node_modules', '.dart_tool', 'Pods'}.contains(base)) continue;
      if (base == 'res') {
        for (final sub in e.listSync(followLinks: false).whereType<Directory>()) {
          final subName = sub.uri.pathSegments.where((s) => s.isNotEmpty).last;
          if (subName != type && !subName.startsWith('$type-')) continue;
          for (final f in sub.listSync().whereType<File>()) {
            final fname = f.uri.pathSegments.last;
            if (fname.startsWith('$name.')) out.add(NavTarget(f.path, 1, 1, label: '$type/$name'));
          }
        }
      } else {
        walk(e, depth + 1);
      }
    }
  }

  walk(Directory(root), 0);
  return out;
}

// --- 짝 파일 ------------------------------------------------------------------

/// [path]의 짝 파일 후보 (있을 법한 순서). `X.axaml` ↔ `X.axaml.cs`, Dart `lib/a.dart` ↔ `test/a_test.dart`,
/// Kotlin·Java `src/main/…/X.kt` ↔ `src/test/…/XTest.kt`, C·Obj-C 헤더 ↔ 구현.
List<String> companionCandidates(String path) {
  final p = path;
  for (final ext in ['.axaml', '.xaml']) {
    if (p.endsWith('$ext.cs')) return [p.substring(0, p.length - 3)];
    if (p.endsWith(ext)) return ['$p.cs'];
  }
  final s = RegExp(r'[/\\]').firstMatch(p) == null ? '/' : p.contains('\\') ? '\\' : '/';
  if (p.endsWith('_test.dart')) {
    final i = p.lastIndexOf('${s}test$s');
    if (i >= 0) return ['${p.substring(0, i)}${s}lib$s${p.substring(i + 6, p.length - 10)}.dart'];
  } else if (p.endsWith('.dart')) {
    final i = p.lastIndexOf('${s}lib$s');
    if (i >= 0) return ['${p.substring(0, i)}${s}test$s${p.substring(i + 5, p.length - 5)}_test.dart'];
  }
  for (final ext in ['.kt', '.java']) {
    if (!p.endsWith(ext)) continue;
    final base = p.substring(0, p.length - ext.length);
    if (base.endsWith('Test') && p.contains('${s}src${s}test$s')) {
      return [base.substring(0, base.length - 4).replaceFirst('${s}src${s}test$s', '${s}src${s}main$s') + ext];
    }
    if (p.contains('${s}src${s}main$s')) return ['${base.replaceFirst('${s}src${s}main$s', '${s}src${s}test$s')}Test$ext'];
  }
  if (p.endsWith('.h')) {
    final base = p.substring(0, p.length - 2);
    return ['$base.m', '$base.mm', '$base.cpp', '$base.cc', '$base.c'];
  }
  for (final ext in ['.m', '.mm', '.cpp', '.cc', '.c']) {
    if (p.endsWith(ext)) return ['${p.substring(0, p.length - ext.length)}.h'];
  }
  return const [];
}

/// [path]의 짝 파일 중 있는 첫 것. 없으면 null.
String? companionOf(String path, {bool Function(String path)? exists}) {
  final has = exists ?? (p) => File(p).existsSync();
  for (final c in companionCandidates(path)) {
    if (has(c)) return c;
  }
  return null;
}

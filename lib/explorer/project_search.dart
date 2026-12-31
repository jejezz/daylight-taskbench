// 프로젝트 검색·바꾸기의 엔진 (PLAN.md 단계 18). 화면과 상태는 project_search_controller.dart·project_search_view.dart.
//
// 파일 목록은 빠른 열기와 같다(`listProjectFiles` — 빌드 산출물·도구 캐시 폴더를 건너뛴다). 찾기와 바꾸기가 같은 규칙으로
// 움직이도록 둘 다 Dart 정규식으로 하고, 줄 단위로 맞춘다(여러 줄에 걸친 일치는 찾지 않는다 — VS Code 의 기본과 같다).
// 에디터에 열려 있는 파일은 디스크가 아니라 편집 중인 글([SearchRequest.overrides])에서 찾는다.

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'project_files.dart';

/// 이보다 큰 파일은 찾지 않는다 (에디터가 여는 한도와 같다).
const maxSearchFileBytes = 2 * 1024 * 1024;

/// 결과를 이만큼 찾으면 멈춘다 — 흔한 낱말 하나로 화면이 멈추지 않게.
const maxSearchMatches = 2000;

/// 미리보기 길이의 기준. 일치가 이 3분의 1보다 오른쪽이면 앞을 자른다.
const _previewMax = 160;

class SearchOptions {
  const SearchOptions({
    this.matchCase = false,
    this.wholeWord = false,
    this.regex = false,
  });

  final bool matchCase;
  final bool wholeWord;
  final bool regex;

  SearchOptions copyWith({bool? matchCase, bool? wholeWord, bool? regex}) =>
      SearchOptions(
        matchCase: matchCase ?? this.matchCase,
        wholeWord: wholeWord ?? this.wholeWord,
        regex: regex ?? this.regex,
      );

  /// [query]를 이 설정의 정규식으로 만든다. 정규식이 틀리면 [FormatException].
  RegExp compile(String query) {
    var source = regex ? query : RegExp.escape(query);
    if (wholeWord) source = '\\b(?:$source)\\b';
    return RegExp(source, caseSensitive: matchCase);
  }
}

/// 한 줄 안의 일치 하나. [line]·[column]은 1부터, [column]·[length]는 UTF-16 단위.
class SearchMatch {
  const SearchMatch({
    required this.line,
    required this.column,
    required this.length,
    required this.preview,
    required this.previewStart,
  });

  final int line;
  final int column;
  final int length;

  /// 화면에 보일 줄 (앞 공백을 걷고, 길면 일치한 곳 앞을 줄였다).
  final String preview;

  /// [preview] 안에서 일치가 시작하는 자리.
  final int previewStart;
}

class FileMatches {
  const FileMatches({required this.path, required this.relative, required this.matches});

  /// 절대 경로.
  final String path;

  /// 저장소 루트 기준 경로 (`/` 구분).
  final String relative;
  final List<SearchMatch> matches;
}

class SearchResult {
  const SearchResult({
    this.files = const [],
    this.truncated = false,
    this.error,
  });

  final List<FileMatches> files;

  /// [maxSearchMatches]에서 멈췄다.
  final bool truncated;

  /// 정규식 오류 같은, 찾기를 시작하지 못한 이유.
  final String? error;

  int get total => files.fold(0, (n, f) => n + f.matches.length);
}

/// 한 번의 찾기. 다른 isolate 로 넘어가므로 값만 담는다.
class SearchRequest {
  const SearchRequest({
    required this.root,
    required this.query,
    this.options = const SearchOptions(),
    this.overrides = const {},
    this.limit = maxSearchMatches,
  });

  final String root;
  final String query;
  final SearchOptions options;

  /// 에디터에 열린 파일의 지금 글 (절대 경로 → 글). 디스크 대신 이것에서 찾는다.
  final Map<String, String> overrides;
  final int limit;
}

/// [request.root] 아래 파일에서 찾는다. 빈 검색어는 빈 결과.
Future<SearchResult> searchProject(SearchRequest request) async {
  if (request.query.isEmpty) return const SearchResult();
  try {
    request.options.compile(request.query);
  } on FormatException catch (e) {
    return SearchResult(error: e.message);
  }
  final files = await listProjectFiles(request.root);
  return Isolate.run(() => searchFiles(request, files));
}

/// [files](root 기준 경로)에서 찾는다. 테스트에서 isolate 없이 부를 수 있게 따로 둔다.
SearchResult searchFiles(SearchRequest request, List<String> files) {
  final RegExp pattern;
  try {
    pattern = request.options.compile(request.query);
  } on FormatException catch (e) {
    return SearchResult(error: e.message);
  }
  final out = <FileMatches>[];
  var total = 0;
  // 탭의 경로는 구분자가 다를 수 있다 (빌드 출력의 `C:/…`를 눌러 연 파일).
  final overrides = {for (final e in request.overrides.entries) _pathKey(e.key): e.value};
  for (final relative in files) {
    final path = _join(request.root, relative);
    final text = overrides[_pathKey(path)] ?? _readText(path);
    if (text == null) continue;
    final matches = <SearchMatch>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = _stripCr(lines[i]);
      for (final m in pattern.allMatches(line)) {
        if (m.end == m.start) continue; // 빈 일치(`^`, `\b` 등)는 보일 것이 없다
        matches.add(_match(line, i, m.start, m.end - m.start));
        if (++total >= request.limit) {
          out.add(FileMatches(path: path, relative: relative, matches: matches));
          return SearchResult(files: out, truncated: true);
        }
      }
    }
    if (matches.isNotEmpty) {
      out.add(FileMatches(path: path, relative: relative, matches: matches));
    }
  }
  return SearchResult(files: out);
}

SearchMatch _match(String line, int index, int start, int length) {
  // 앞 들여쓰기는 걷는다. 일치가 오른쪽으로 멀면 앞을 잘라 "…"로 보인다.
  final indent = line.length - line.trimLeft().length;
  var from = start < indent ? start : indent;
  var prefix = '';
  if (start - from > _previewMax ~/ 3) {
    from = start - 20;
    prefix = '…';
  }
  var preview = prefix + line.substring(from).trimRight();
  if (preview.length > _previewMax * 2) preview = preview.substring(0, _previewMax * 2);
  return SearchMatch(
    line: index + 1,
    column: start + 1,
    length: length,
    preview: preview,
    previewStart: prefix.length + start - from,
  );
}

/// [text]의 일치를 모두 바꾼 글과 바꾼 개수. 찾기와 같은 규칙(줄 단위)이다. 정규식이면 `$1`·`$&`를 그룹으로 바꾸고
/// `$$`는 `$` 하나다. 줄바꿈(`\r\n`/`\n`)은 그대로 둔다.
(String, int) replaceInText(
  String text,
  String query,
  String replacement,
  SearchOptions options,
) {
  final pattern = options.compile(query);
  var count = 0;
  final lines = text.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final raw = lines[i];
    final cr = raw.endsWith('\r');
    final line = cr ? raw.substring(0, raw.length - 1) : raw;
    var changed = false;
    final replaced = line.replaceAllMapped(pattern, (m) {
      if (m.end == m.start) return m[0]!;
      count++;
      changed = true;
      return options.regex ? _expand(replacement, m) : replacement;
    });
    if (changed) lines[i] = cr ? '$replaced\r' : replaced;
  }
  return (lines.join('\n'), count);
}

String _expand(String template, Match m) =>
    template.replaceAllMapped(RegExp(r'\$(\$|&|\d+)'), (t) {
      final g = t[1]!;
      if (g == r'$') return r'$';
      if (g == '&') return m[0]!;
      final n = int.parse(g);
      return n <= m.groupCount ? (m[n] ?? '') : t[0]!;
    });

String _stripCr(String line) =>
    line.endsWith('\r') ? line.substring(0, line.length - 1) : line;

/// 경로 비교용 키: 구분자를 `/`로 통일하고 Windows 에서는 대소문자를 무시한다.
String _pathKey(String path) {
  final p = path.replaceAll('\\', '/');
  return Platform.isWindows ? p.toLowerCase() : p;
}

String _join(String root, String relative) {
  final sep = Platform.pathSeparator;
  final rel = sep == '/' ? relative : relative.replaceAll('/', sep);
  return root.endsWith(sep) ? '$root$rel' : '$root$sep$rel';
}

/// 글로 읽을 수 있는 파일이면 그 글. 너무 크거나, UTF-8 이 아니거나, NUL 이 든(바이너리) 파일은 null.
String? _readText(String path) {
  try {
    final file = File(path);
    if (file.lengthSync() > maxSearchFileBytes) return null;
    final bytes = file.readAsBytesSync();
    final head = bytes.length < 8000 ? bytes.length : 8000;
    for (var i = 0; i < head; i++) {
      if (bytes[i] == 0) return null;
    }
    return utf8.decode(bytes);
  } on Object {
    return null;
  }
}

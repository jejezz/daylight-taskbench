// LSP 메시지에서 쓰는 값들 (PLAN.md 단계 21). 필요한 것만 — 위치·범위·진단·완성·호버·편집.
// 줄·칸은 0부터, 칸은 UTF-16 (Dart 문자열 인덱스와 같다).

import 'dart:io';

/// 파일 경로 ↔ `file://` URI.
String pathToUri(String path) => Uri.file(path).toString();

String? uriToPath(String uri) {
  try {
    final u = Uri.parse(uri);
    return u.scheme == 'file' ? u.toFilePath() : null;
  } on Object {
    return null;
  }
}

/// 경로 비교용 키 (구분자 통일, Windows 는 대소문자 무시).
String lspPathKey(String path) {
  final p = path.replaceAll('\\', '/');
  return Platform.isWindows ? p.toLowerCase() : p;
}

class LspPosition {
  const LspPosition(this.line, this.character);

  final int line;
  final int character;

  static LspPosition fromJson(Object? j) {
    final m = j is Map ? j : const {};
    return LspPosition((m['line'] as num?)?.toInt() ?? 0, (m['character'] as num?)?.toInt() ?? 0);
  }

  Map<String, Object> toJson() => {'line': line, 'character': character};

  @override
  bool operator ==(Object other) => other is LspPosition && other.line == line && other.character == character;

  @override
  int get hashCode => Object.hash(line, character);

  @override
  String toString() => '$line:$character';
}

class LspRange {
  const LspRange(this.start, this.end);

  final LspPosition start;
  final LspPosition end;

  static LspRange fromJson(Object? j) {
    final m = j is Map ? j : const {};
    return LspRange(LspPosition.fromJson(m['start']), LspPosition.fromJson(m['end']));
  }

  @override
  String toString() => '[$start-$end]';
}

class LspLocation {
  const LspLocation(this.path, this.range);

  final String path;
  final LspRange range;

  /// Location · LocationLink · 그 목록 · null 을 모두 받는다.
  static List<LspLocation> listFromJson(Object? j) {
    final items = j is List ? j : (j == null ? const [] : [j]);
    final out = <LspLocation>[];
    for (final e in items) {
      if (e is! Map) continue;
      final uri = (e['uri'] ?? e['targetUri']) as String?;
      final range = e['targetSelectionRange'] ?? e['range'] ?? e['targetRange'];
      final path = uri == null ? null : uriToPath(uri);
      if (path == null) continue;
      out.add(LspLocation(path, LspRange.fromJson(range)));
    }
    return out;
  }
}

/// 서버가 보낸 진단 하나. [severity]: 1 오류, 2 경고, 3 정보, 4 힌트.
class LspDiagnostic {
  const LspDiagnostic({required this.range, required this.severity, required this.message, this.code, this.source});

  final LspRange range;
  final int severity;
  final String message;
  final String? code;
  final String? source;

  static LspDiagnostic fromJson(Map j) => LspDiagnostic(
    range: LspRange.fromJson(j['range']),
    severity: (j['severity'] as num?)?.toInt() ?? 1,
    message: '${j['message'] ?? ''}',
    code: j['code']?.toString(),
    source: j['source'] as String?,
  );
}

class LspTextEdit {
  const LspTextEdit(this.range, this.newText);

  final LspRange range;
  final String newText;

  static LspTextEdit fromJson(Map j) => LspTextEdit(LspRange.fromJson(j['range']), '${j['newText'] ?? ''}');
}

/// 완성 후보 하나.
class LspCompletionItem {
  const LspCompletionItem({
    required this.label,
    this.kind,
    this.detail,
    this.documentation,
    this.insertText,
    this.filterText,
    this.sortText,
    this.textEdit,
    this.snippet = false,
  });

  final String label;

  /// CompletionItemKind (2 메서드, 3 함수, 5 필드, 6 변수, 7 클래스, 10 속성, 14 키워드 …).
  final int? kind;
  final String? detail;
  final String? documentation;
  final String? insertText;
  final String? filterText;
  final String? sortText;
  final LspTextEdit? textEdit;

  /// [insertText]·[textEdit]의 글이 snippet (`${1:x}`) 형식인가.
  final bool snippet;

  /// 걸러 낼 때 견주는 글.
  String get filter => filterText ?? label;

  static LspCompletionItem fromJson(Map j) {
    final edit = j['textEdit'];
    LspTextEdit? textEdit;
    if (edit is Map) {
      // InsertReplaceEdit 는 `insert` 범위를 쓴다.
      final range = edit['range'] ?? edit['insert'];
      textEdit = LspTextEdit(LspRange.fromJson(range), '${edit['newText'] ?? ''}');
    }
    final doc = j['documentation'];
    return LspCompletionItem(
      label: '${j['label'] ?? ''}',
      kind: (j['kind'] as num?)?.toInt(),
      detail: j['detail'] as String?,
      documentation: doc is Map ? doc['value'] as String? : doc as String?,
      insertText: j['insertText'] as String?,
      filterText: j['filterText'] as String?,
      sortText: j['sortText'] as String?,
      textEdit: textEdit,
      snippet: (j['insertTextFormat'] as num?)?.toInt() == 2,
    );
  }
}

class LspCompletionList {
  const LspCompletionList(this.items, {this.isIncomplete = false});

  final List<LspCompletionItem> items;

  /// 더 치면 서버에 다시 물어야 하는가.
  final bool isIncomplete;

  static LspCompletionList fromJson(Object? j) {
    if (j is List) return LspCompletionList([for (final e in j) if (e is Map) LspCompletionItem.fromJson(e)]);
    if (j is Map) {
      final items = j['items'];
      return LspCompletionList(
        [if (items is List) for (final e in items) if (e is Map) LspCompletionItem.fromJson(e)],
        isIncomplete: j['isIncomplete'] == true,
      );
    }
    return const LspCompletionList([]);
  }
}

/// 호버 글 (Markdown 이면 그대로 — 화면이 가볍게 정리한다).
class LspHover {
  const LspHover(this.text, {this.range});

  final String text;
  final LspRange? range;

  static LspHover? fromJson(Object? j) {
    if (j is! Map) return null;
    String part(Object? c) {
      if (c is String) return c;
      if (c is Map) return '${c['value'] ?? ''}';
      if (c is List) return c.map(part).where((s) => s.isNotEmpty).join('\n\n');
      return '';
    }

    final text = part(j['contents']).trim();
    if (text.isEmpty) return null;
    return LspHover(text, range: j['range'] == null ? null : LspRange.fromJson(j['range']));
  }
}

/// 여러 파일에 걸친 편집 (이름 바꾸기의 결과). 파일 경로 → 편집들.
class LspWorkspaceEdit {
  const LspWorkspaceEdit(this.changes);

  final Map<String, List<LspTextEdit>> changes;

  int get editCount => changes.values.fold(0, (n, e) => n + e.length);

  static LspWorkspaceEdit fromJson(Object? j) {
    final out = <String, List<LspTextEdit>>{};
    if (j is! Map) return LspWorkspaceEdit(out);
    final changes = j['changes'];
    if (changes is Map) {
      changes.forEach((uri, edits) {
        final path = uriToPath('$uri');
        if (path == null || edits is! List) return;
        (out[path] ??= []).addAll([for (final e in edits) if (e is Map) LspTextEdit.fromJson(e)]);
      });
    }
    final docs = j['documentChanges'];
    if (docs is List) {
      for (final d in docs) {
        if (d is! Map || d['textDocument'] is! Map) continue; // 파일 만들기·이름 바꾸기·지우기는 다루지 않는다
        final path = uriToPath('${(d['textDocument'] as Map)['uri']}');
        final edits = d['edits'];
        if (path == null || edits is! List) continue;
        (out[path] ??= []).addAll([for (final e in edits) if (e is Map) LspTextEdit.fromJson(e)]);
      }
    }
    return LspWorkspaceEdit(out);
  }
}

/// [text]에 [edits]를 적용한다 (서로 겹치지 않는다고 가정, 뒤에서부터).
String applyTextEdits(String text, List<LspTextEdit> edits) {
  final lineStarts = <int>[0];
  for (var i = 0; i < text.length; i++) {
    if (text.codeUnitAt(i) == 10) lineStarts.add(i + 1);
  }
  int offsetOf(LspPosition p) {
    if (p.line >= lineStarts.length) return text.length;
    final start = lineStarts[p.line];
    final end = p.line + 1 < lineStarts.length ? lineStarts[p.line + 1] - 1 : text.length;
    return (start + p.character).clamp(start, end);
  }

  final sorted = [...edits]..sort((a, b) => offsetOf(b.range.start) - offsetOf(a.range.start));
  var out = text;
  for (final e in sorted) {
    out = out.replaceRange(offsetOf(e.range.start), offsetOf(e.range.end), e.newText);
  }
  return out;
}

/// snippet 글(`foo(${1:a}, ${2:b})$0`)을 보통 글로 바꾸고, 첫 자리표의 위치(글 안의 인덱스)를 돌려준다.
(String, int?) expandSnippet(String snippet) {
  final out = StringBuffer();
  int? cursor;
  var i = 0;
  while (i < snippet.length) {
    final c = snippet[i];
    if (c == r'\' && i + 1 < snippet.length) {
      out.write(snippet[i + 1]);
      i += 2;
      continue;
    }
    if (c == r'$') {
      final m = RegExp(r'^\$(\d+)|^\$\{(\d+)(?::([^}]*))?\}').matchAsPrefix(snippet.substring(i));
      if (m != null) {
        final n = int.parse(m.group(1) ?? m.group(2)!);
        final placeholder = m.group(3) ?? '';
        if (n != 0 && cursor == null) cursor = out.length;
        out.write(placeholder);
        i += m.end;
        continue;
      }
    }
    out.write(c);
    i++;
  }
  return (out.toString(), cursor);
}

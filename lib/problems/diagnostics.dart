// 명령 출력 한 줄에서 오류·경고를 읽는다 (PLAN.md 단계 19). 경로는 출력에 적힌 그대로다 — 실제 파일로 푸는 것은
// problems_controller.dart 의 몫이다.
//
// 읽는 형식:
// - `dart analyze --format=machine`: `ERROR|COMPILE_TIME_ERROR|CODE|/abs/a.dart|3|5|4|메시지`
// - `dart analyze`/`flutter analyze` 글 형식: `  error - lib/a.dart:3:5 - 메시지 - code`, `  error • 메시지 • lib/a.dart:3:5 • code`
// - Dart 컴파일러(`flutter run`/`build`)·clang·swift·javac·AAPT: `경로:줄(:칸): error|warning|note: 메시지`
// - MSBuild(`dotnet build`)·tsc: `경로(줄,칸): error CS1002: 메시지 [프로젝트]`
// - Kotlin(Gradle): `e: file:///경로:줄:칸 메시지`, `w: 경로: (줄, 칸): 메시지`

import 'dart:io';

enum Severity { error, warning, info }

/// 출력에서 읽은 문제 하나. [path]는 출력에 적힌 그대로(상대 경로일 수 있다).
class RawDiagnostic {
  const RawDiagnostic({
    required this.path,
    required this.line,
    this.column = 1,
    required this.severity,
    required this.message,
    this.code,
  });

  final String path;
  final int line;
  final int column;
  final Severity severity;
  final String message;
  final String? code;

  @override
  String toString() => 'RawDiagnostic($severity $path:$line:$column $message${code == null ? '' : ' [$code]'})';
}

final _ansi = RegExp(r'\x1B\[[0-9;?]*[A-Za-z]');

final _machine = RegExp(
  r'^(ERROR|WARNING|INFO)\|[^|]*\|([^|]*)\|(.+)\|(\d+)\|(\d+)\|\d+\|(.*)$',
);
final _analyzeDash = RegExp(
  r'^\s*(error|warning|info) - (.+?):(\d+):(\d+) - (.+?)(?: - ([a-z0-9_]+))?\s*$',
);
final _analyzeBullet = RegExp(
  r'^\s*(error|warning|info) • (.+?) • (.+?):(\d+):(\d+) • ([a-z0-9_]+)\s*$',
);
final _msbuild = RegExp(
  r'^\s*(.+?)\((\d+)(?:,(\d+))?(?:,\d+,\d+)?\)\s*:\s*(error|warning)\s*([A-Za-z]+\d+)?\s*:\s*(.*?)(?:\s+\[[^\]]+\])?\s*$',
  caseSensitive: false,
);
final _kotlin = RegExp(
  r'^(e|w|i): (?:(file:\S+?)|(.+?)):(\d+):(\d+):? (.*)$',
);
final _kotlinOld = RegExp(r'^(e|w|i): (.+?): \((\d+), (\d+)\): (.*)$');
final _generic = RegExp(
  r'^(?:ERROR: )?(.+?):(\d+):(?:(\d+):)? ?(?:AAPT: )?(fatal error|error|warning|note|Error|Warning): (.*)$',
);

/// 줄 하나를 읽는다. 문제가 아니면 null. 줄 끝의 `\r`과 색 코드는 걷어 낸다.
RawDiagnostic? parseDiagnosticLine(String raw) {
  final line = raw.replaceAll(_ansi, '').replaceAll('\r', '');
  if (line.length < 6 || line.length > 4000) return null;

  var m = _machine.firstMatch(line);
  if (m != null) {
    return RawDiagnostic(
      path: m[3]!,
      line: int.parse(m[4]!),
      column: int.parse(m[5]!),
      severity: _severity(m[1]!),
      message: m[6]!.trim(),
      code: m[2]!.isEmpty ? null : m[2]!.toLowerCase(),
    );
  }
  m = _analyzeDash.firstMatch(line);
  if (m != null) {
    return RawDiagnostic(
      path: m[2]!,
      line: int.parse(m[3]!),
      column: int.parse(m[4]!),
      severity: _severity(m[1]!),
      message: m[5]!.trim(),
      code: m[6],
    );
  }
  m = _analyzeBullet.firstMatch(line);
  if (m != null) {
    return RawDiagnostic(
      path: m[3]!,
      line: int.parse(m[4]!),
      column: int.parse(m[5]!),
      severity: _severity(m[1]!),
      message: m[2]!.trim(),
      code: m[6],
    );
  }
  m = _kotlin.firstMatch(line);
  if (m != null) {
    final url = m[2];
    return RawDiagnostic(
      path: url != null ? _fromFileUrl(url) : m[3]!,
      line: int.parse(m[4]!),
      column: int.parse(m[5]!),
      severity: _kotlinSeverity(m[1]!),
      message: m[6]!.trim(),
    );
  }
  m = _kotlinOld.firstMatch(line);
  if (m != null) {
    return RawDiagnostic(
      path: m[2]!,
      line: int.parse(m[3]!),
      column: int.parse(m[4]!),
      severity: _kotlinSeverity(m[1]!),
      message: m[5]!.trim(),
    );
  }
  m = _msbuild.firstMatch(line);
  if (m != null && _looksLikePath(m[1]!)) {
    return RawDiagnostic(
      path: m[1]!.trim(),
      line: int.parse(m[2]!),
      column: m[3] == null ? 1 : int.parse(m[3]!),
      severity: _severity(m[4]!),
      message: m[6]!.trim(),
      code: m[5],
    );
  }
  m = _generic.firstMatch(line);
  if (m != null && _looksLikePath(m[1]!)) {
    final file = m[1]!.trim();
    return RawDiagnostic(
      path: file.startsWith('file:') ? _fromFileUrl(file) : file,
      line: int.parse(m[2]!),
      column: m[3] == null ? 1 : int.parse(m[3]!),
      severity: _severity(m[4]!),
      message: m[5]!.trim(),
    );
  }
  return null;
}

/// 이 줄이 나오면 그 명령에서 앞서 읽은 문제를 버린다 — `flutter run`의 hot reload·restart 는 다시 컴파일하므로,
/// 고친 오류가 목록에 남지 않게 한다 (아직 틀렸으면 그 뒤에 다시 나온다).
bool isDiagnosticsReset(String line) =>
    line.contains('Performing hot reload') ||
    line.contains('Performing hot restart');

Severity _severity(String s) => switch (s.toLowerCase()) {
  'error' || 'fatal error' => Severity.error,
  'warning' => Severity.warning,
  _ => Severity.info,
};

Severity _kotlinSeverity(String s) => switch (s) {
  'e' => Severity.error,
  'w' => Severity.warning,
  _ => Severity.info,
};

/// 경로처럼 보이는가: 확장자가 있고 공백으로 시작하지 않는다 (`Error: x.y:3:` 같은 문장을 거른다).
bool _looksLikePath(String s) {
  final t = s.trim();
  if (t.isEmpty || t.contains('  ')) return false;
  final name = t.split(RegExp(r'[/\\]')).last;
  return RegExp(r'\.[A-Za-z0-9]+$').hasMatch(name);
}

String _fromFileUrl(String url) {
  try {
    return Uri.parse(url).toFilePath(windows: Platform.isWindows);
  } on Object {
    return url.replaceFirst(RegExp(r'^file:/+'), '/');
  }
}

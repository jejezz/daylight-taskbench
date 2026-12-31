// 오류 형식 읽기 (PLAN.md 단계 19). 아래 줄들은 실제 도구 출력을 그대로 옮긴 것이다 (dart 3.x, javac, dotnet 9 한국어).

import 'package:daylight_taskbench/problems/diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../path_support.dart';

void main() {
  test('dart analyze --format=machine', () {
    final d = parseDiagnosticLine(
      "ERROR|COMPILE_TIME_ERROR|UNDEFINED_IDENTIFIER|/tmp/dproj/lib/main.dart|2|9|1|Undefined name 'x'.",
    )!;
    expect(d.path, '/tmp/dproj/lib/main.dart');
    expect((d.line, d.column), (2, 9));
    expect(d.severity, Severity.error);
    expect(d.message, "Undefined name 'x'.");
    expect(d.code, 'undefined_identifier');
    expect(
      parseDiagnosticLine('WARNING|STATIC_WARNING|UNUSED_LOCAL_VARIABLE|/a/b.dart|3|7|6|unused')!.severity,
      Severity.warning,
    );
    expect(parseDiagnosticLine('INFO|LINT|PREFER_CONST|/a/b.dart|1|1|1|x')!.severity, Severity.info);
  });

  test('dart analyze 글 형식 (- 구분)', () {
    final d = parseDiagnosticLine(
      "  error - lib/main.dart:2:9 - Undefined name 'x'. Try correcting the name. - undefined_identifier",
    )!;
    expect(d.path, 'lib/main.dart');
    expect((d.line, d.column), (2, 9));
    expect(d.message, "Undefined name 'x'. Try correcting the name.");
    expect(d.code, 'undefined_identifier');
    expect(parseDiagnosticLine('warning - lib/a.dart:3:7 - unused - unused_local_variable')!.severity, Severity.warning);
  });

  test('flutter analyze 글 형식 (• 구분)', () {
    final d = parseDiagnosticLine("   info • Prefer const • lib/a.dart:10:3 • prefer_const_constructors")!;
    expect(d.severity, Severity.info);
    expect(d.path, 'lib/a.dart');
    expect((d.line, d.column), (10, 3));
    expect(d.code, 'prefer_const_constructors');
  });

  test('Dart 컴파일러 (flutter run·build)', () {
    final d = parseDiagnosticLine("lib/main.dart:2:9: Error: Undefined name 'x'.")!;
    expect(d.path, 'lib/main.dart');
    expect((d.line, d.column), (2, 9));
    expect(d.severity, Severity.error);
    expect(d.message, "Undefined name 'x'.");
    expect(parseDiagnosticLine('lib/a.dart:1:1: Warning: something')!.severity, Severity.warning);
    expect(parseDiagnosticLine('lib/a.dart:1:1: Context: Found this candidate'), isNull);
  });

  test('javac (칸 없음)', () {
    final d = parseDiagnosticLine('Main.java:1: error: cannot find symbol')!;
    expect(d.path, 'Main.java');
    expect((d.line, d.column), (1, 1));
    expect(d.message, 'cannot find symbol');
  });

  test('MSBuild (dotnet build) — 프로젝트 꼬리를 걷고 코드를 읽는다', () {
    final d = parseDiagnosticLine(
      "/tmp/cs/Program.cs(1,9): error CS0029: 암시적으로 'string' 형식을 'int' 형식으로 변환할 수 없습니다. [/tmp/cs/cs.csproj]",
    )!;
    expect(d.path, '/tmp/cs/Program.cs');
    expect((d.line, d.column), (1, 9));
    expect(d.severity, Severity.error);
    expect(d.code, 'CS0029');
    expect(d.message, "암시적으로 'string' 형식을 'int' 형식으로 변환할 수 없습니다.");
    final w = parseDiagnosticLine(r'  C:\p\App.axaml.cs(12,5): warning CS8618: Non-nullable field [C:\p\App.csproj]')!;
    expect(w.path, r'C:\p\App.axaml.cs');
    expect(w.severity, Severity.warning);
  });

  test('tsc', () {
    final d = parseDiagnosticLine("src/a.ts(12,5): error TS2304: Cannot find name 'x'.")!;
    expect(d.path, 'src/a.ts');
    expect(d.code, 'TS2304');
  });

  test('Kotlin (Gradle) — 새·옛 형식, build.gradle.kts', () {
    final a = parseDiagnosticLine('e: file:///p/app/src/main/kotlin/Main.kt:12:5 Unresolved reference: foo')!;
    expect(slashed(a.path), '/p/app/src/main/kotlin/Main.kt');
    expect((a.line, a.column), (12, 5));
    expect(a.message, 'Unresolved reference: foo');
    final b = parseDiagnosticLine('w: /p/Main.kt: (3, 7): Variable is never used')!;
    expect(b.severity, Severity.warning);
    expect((b.line, b.column), (3, 7));
    final c = parseDiagnosticLine('e: /p/build.gradle.kts:4:1: Unresolved reference: android')!;
    expect(c.path, '/p/build.gradle.kts');
    expect(c.message, 'Unresolved reference: android');
  });

  test('clang·swift·AAPT', () {
    expect(parseDiagnosticLine('/p/ios/Runner/AppDelegate.swift:7:3: error: cannot find x')!.line, 7);
    final aapt = parseDiagnosticLine('ERROR: /p/res/layout/main.xml:12: AAPT: error: attribute x not found.')!;
    expect(aapt.path, '/p/res/layout/main.xml');
    expect(aapt.line, 12);
    expect(parseDiagnosticLine('/p/a.m:3:1: note: previous definition')!.severity, Severity.info);
  });

  test('문제가 아닌 줄은 null', () {
    for (final line in [
      'Running Gradle task \'assembleDebug\'...',
      'Launching lib/main.dart on macOS in debug mode...',
      'Error: Gradle task assembleDebug failed with exit code 1',
      'See http://example.com:80/a.html:3 for details',
      '2 issues found.',
      '',
    ]) {
      expect(parseDiagnosticLine(line), isNull, reason: line);
    }
  });

  test('색 코드와 CR 은 걷는다', () {
    final d = parseDiagnosticLine('\x1B[31mlib/a.dart:3:4: Error: boom\x1B[0m\r')!;
    expect(d.message, 'boom');
  });

  test('hot reload·restart 시작 줄', () {
    expect(isDiagnosticsReset('Performing hot reload...'), isTrue);
    expect(isDiagnosticsReset('Performing hot restart...'), isTrue);
    expect(isDiagnosticsReset('Reloaded 1 of 600 libraries'), isFalse);
  });
}

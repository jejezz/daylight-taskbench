// 문제 목록 (PLAN.md 단계 19): 기록(CommandLog)에서 모으기, 명령별 교체, 경로 풀기, 도는 명령 읽기, dart analyze.

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/problems/problems_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../path_support.dart';

/// 있는 파일: 이 집합에 든 경로만.
ProblemsController _make(CommandLog log, Set<String> files, {List<String> bases = const ['/repo']}) {
  final c = ProblemsController(log: log, basesOf: () => bases, exists: (p) => files.contains(slashed(p)));
  addTearDown(c.dispose);
  return c;
}

CommandLogEntry _finish(CommandLog log, List<String> args, String output, {String? cwd, int code = 1}) {
  final e = log.start(args, workingDirectory: cwd)
    ..append(output)
    ..exitCode = code;
  log.update();
  return e;
}

void main() {
  test('빌드 명령의 출력에서 모으고, 경로는 명령 폴더 → 저장소 루트 순으로 푼다', () {
    final log = CommandLog();
    final c = _make(log, {'/repo/app/lib/main.dart', '/repo/README.md'});
    _finish(log, ['flutter', 'build', 'apk'], "lib/main.dart:2:9: Error: Undefined name 'x'.\nREADME.md:1:1: warning: odd\nlib/gone.dart:1:1: Error: nope\n", cwd: '/repo/app');
    expect(c.all.map((d) => (slashed(d.path), d.severity)), [
      ('/repo/app/lib/main.dart', Severity.error),
      ('/repo/README.md', Severity.warning),
    ]);
    expect(c.errorCount, 1);
    expect(c.warningCount, 1);
    expect(c.all.first.source, 'flutter');
  });

  test('빌드 도구가 아닌 명령(git)은 읽지 않는다', () {
    final log = CommandLog();
    final c = _make(log, {'/repo/a.dart'});
    _finish(log, ['git', 'show'], 'a.dart:1:1: error: looks like one\n', cwd: '/repo');
    expect(c.all, isEmpty);
  });

  test('같은 명령을 다시 돌리면 앞 결과를 버리고, 다른 명령의 결과는 남는다', () {
    final log = CommandLog();
    final c = _make(log, {'/repo/A.cs', '/repo/B.cs'});
    _finish(log, ['dotnet', 'build'], '/repo/A.cs(1,1): error CS1: a [/repo/x.csproj]\n', cwd: '/repo');
    _finish(log, ['dotnet', 'test'], '/repo/B.cs(2,2): warning CS2: b [/repo/x.csproj]\n', cwd: '/repo');
    expect(c.all, hasLength(2));
    _finish(log, ['dotnet', 'build'], 'Build succeeded.\n', cwd: '/repo', code: 0);
    expect(c.all.single.path, '/repo/B.cs');
  });

  test('MSBuild 가 같은 오류를 두 번 찍어도 한 번만', () {
    final log = CommandLog();
    final c = _make(log, {'/repo/A.cs'});
    const line = '/repo/A.cs(1,9): error CS0029: x [/repo/a.csproj]\n';
    _finish(log, ['dotnet', 'build'], line + line, cwd: '/repo');
    expect(c.all, hasLength(1));
  });

  test('도는 명령은 줄이 끝날 때마다 읽고, hot reload 가 시작되면 그 명령의 문제를 비운다', () {
    final log = CommandLog();
    final c = _make(log, {'/repo/lib/a.dart'});
    final e = log.start(['flutter', 'run'], workingDirectory: '/repo');
    e.append('lib/a.dart:3:1: Err');
    log.update();
    expect(c.all, isEmpty, reason: '줄이 아직 끝나지 않았다');
    e.append('or: boom\n');
    log.update();
    expect(c.all.single.line, 3);
    e.append('Performing hot reload...\nReloaded 1 of 9 libraries\n');
    log.update();
    expect(c.all, isEmpty);
    e.append('Performing hot reload...\nlib/a.dart:5:1: Error: still\n');
    log.update();
    expect(c.all.single.line, 5);
  });

  test('forFile 은 그 파일의 문제를 줄 순으로', () {
    final log = CommandLog();
    final c = _make(log, {'/repo/a.dart', '/repo/b.dart'});
    _finish(log, ['dart', 'analyze', '--format=machine', '.'], [
      'INFO|LINT|X|/repo/a.dart|9|1|1|late',
      'ERROR|E|Y|/repo/a.dart|2|1|1|early',
      'ERROR|E|Y|/repo/b.dart|1|1|1|other',
    ].join('\n'), cwd: '/repo');
    expect(c.forFile('/repo/a.dart').map((d) => d.line), [2, 9]);
    expect(c.all.first.source, 'dart analyze');
  });

  test('비우기는 지금 목록만 비우고, 새 출력은 다시 들어온다', () {
    final log = CommandLog();
    final c = _make(log, {'/repo/a.dart'});
    final e = log.start(['flutter', 'run'], workingDirectory: '/repo')..append('a.dart:1:1: Error: x\n');
    log.update();
    c.clear();
    expect(c.all, isEmpty);
    e.append('a.dart:2:1: Error: y\n');
    log.update();
    expect(c.all.single.line, 2);
  });

  test('dartProjectOf 는 가까운 pubspec.yaml 폴더, 루트를 넘지 않는다', () {
    final d = Directory.systemTemp.createTempSync('problems_');
    addTearDown(() => d.deleteSync(recursive: true));
    File('${d.path}/app/lib/src/a.dart').createSync(recursive: true);
    File('${d.path}/app/pubspec.yaml').writeAsStringSync('name: app');
    File('${d.path}/tool/x.dart').createSync(recursive: true);
    expect(dartProjectOf('${d.path}/app/lib/src/a.dart', stopAt: d.path), '${d.path}/app');
    expect(dartProjectOf('${d.path}/tool/x.dart', stopAt: d.path), isNull);
  });

  test('analyze 는 진짜 dart analyze 를 돌려 결과를 목록에 넣는다', () async {
    final d = Directory.systemTemp.createTempSync('problems_');
    addTearDown(() => d.deleteSync(recursive: true));
    File('${d.path}/pubspec.yaml').writeAsStringSync('name: p\nenvironment:\n  sdk: ^3.0.0\n');
    File('${d.path}/lib/main.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('void main() {\n  print(x);\n}\n');
    final log = CommandLog();
    final c = ProblemsController(
      log: log,
      basesOf: () => [d.path],
      runner: CommandRunner(log: log, path: Platform.environment['PATH'] ?? ''),
    );
    addTearDown(c.dispose);
    await c.analyze(d.path);
    final errors = c.all.where((e) => e.severity == Severity.error).toList();
    expect(errors, isNotEmpty, reason: log.last?.output);
    expect(errors.first.path, endsWith('main.dart'));
    expect(errors.first.line, 2);
    expect(c.analyzing, isFalse);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('언어 서버의 진단(live)은 파일별로 바꾸고, 대신하는 명령(dart analyze)의 결과를 가린다, 서버가 끝나면 지운다', () {
    final log = CommandLog();
    final c = _make(log, {'/repo/a.dart', '/repo/b.dart'});
    _finish(log, ['dart', 'analyze', '--format=machine', '.'], 'ERROR|E|Y|/repo/a.dart|2|1|1|stale', cwd: '/repo');
    _finish(log, ['flutter', 'build', 'apk'], "b.dart:1:1: Error: build\n", cwd: '/repo');
    expect(c.all, hasLength(2));
    Diagnostic d(String path, int line, String msg) =>
        Diagnostic(path: path, line: line, column: 1, severity: Severity.error, message: msg, source: 'Dart (LSP)');
    c.setLive('Dart (LSP)', '/repo/a.dart', [d('/repo/a.dart', 5, 'live')], replaces: 'dart analyze');
    expect(c.all.map((e) => e.message), ['live', 'build'], reason: 'dart analyze 는 가리고, flutter 결과는 남는다');
    c.setLive('Dart (LSP)', '/repo/a.dart', const []);
    expect(c.all.map((e) => e.message), ['build']);
    c.setLive('Dart (LSP)', '/repo/b.dart', [d('/repo/b.dart', 3, 'live b')], replaces: 'dart analyze');
    expect(c.forFile('/repo/b.dart').map((e) => e.message), ['build', 'live b']);
    c.clearLive('Dart (LSP)');
    expect(c.all.map((e) => e.message), ['stale', 'build'], reason: '서버가 없으면 dart analyze 결과가 다시 보인다');
  });
}

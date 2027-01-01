// 베타 번호(beta.1 · 2 · 3)와 지난 빌드 다시 쓰기 (docs/RELEASE_WIZARD.md §2). git 은 진짜, 나머지 명령은 가짜다.

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/flutty/beta/beta_controller.dart';
import 'package:daylight_taskbench/docks/flutty/beta/beta_number.dart';
import 'package:daylight_taskbench/docks/flutty/beta/beta_plan.dart';
import 'package:daylight_taskbench/docks/flutty/flutter/flutter_project.dart';
import 'package:daylight_taskbench/docks/flutty/install/build_options.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test_support.dart';

class _Runner extends CommandRunner {
  _Runner() : super(log: CommandLog(), path: Platform.environment['PATH'] ?? '');

  /// git 말고 실행한 명령.
  final ran = <String>[];
  String identity = '';
  void Function()? onBuild;
  int buildExit = 0;

  @override
  Future<CommandResult> run(
    List<String> args, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool quiet = false,
    String? stdin,
    RunHandle? handle,
    RunHandle? cancel,
    bool keepStdinOpen = false,
    void Function(String chunk)? onOutput,
  }) async {
    if (args.first == 'git') {
      final r = await Process.run('git', args.skip(1).toList(), workingDirectory: workingDirectory);
      return CommandResult(r.exitCode, '${r.stdout}', '${r.stderr}');
    }
    if (args.first == 'security') return CommandResult(0, identity, '');
    ran.add(args.first);
    if (args.first == 'flutter') {
      onBuild?.call();
      return CommandResult(buildExit, '', '');
    }
    return const CommandResult(0, '', '');
  }
}

void main() {
  test('번호 규칙: 같은 커밋 그대로일 때만 번호가 그대로다', () {
    int next(BetaMark? last, {String? commit = 'b', bool dirty = false}) =>
        nextBetaNumber(last, commit: commit, dirty: dirty);
    expect(next(null), 1);
    expect(next(const BetaMark(number: 2, commit: 'a')), 3);
    expect(next(const BetaMark(number: 2, commit: 'b')), 2);
    expect(next(const BetaMark(number: 2, commit: 'b'), dirty: true), 3);
    expect(next(const BetaMark(number: 2, commit: 'b', dirty: true)), 3);
    expect(next(const BetaMark(number: 2), commit: null), 3);
  });

  test('번호가 붙는 버전과 붙지 않는 버전', () {
    String? v(String pubspec, {bool tagged = false}) =>
        betaVersionFor(pubspec, tagged: tagged, sha: 'abc', numberOf: (_, atLeast) => atLeast > 3 ? atLeast : 3)?.full;
    expect(v('2.0.1+40'), '2.0.1-beta.3+abc');
    expect(v('2.0.0+40', tagged: true), '2.0.1-beta.3+abc');
    // 공개한 베타 뒤에는 번호만 잇는다.
    expect(v('2.0.1-beta.4+41', tagged: true), '2.0.1-beta.5+abc');
    expect(v('2.0.1-rc.1+41', tagged: true), '2.0.1-rc.1.beta.3+abc');
    // 태그하지 않은 프리릴리스는 사용자가 정한 이름 그대로다.
    expect(v('1.4.0-rc.1+40'), '1.4.0-rc.1+abc');
  });

  test('저장한 번호: 깨진 값은 없는 것으로 보고, 오래된 버전은 버린다', () {
    expect(BetaNumbers.decode('{oops')['x'], isNull);
    expect(BetaNumbers.decode('{"x":{"n":"3"}}')['x'], isNull);
    var n = const BetaNumbers();
    for (var i = 0; i < 15; i++) {
      n = n.record('1.0.$i-beta', BetaMark(number: i + 1, commit: 'c$i', dirty: i.isOdd));
    }
    final back = BetaNumbers.decode(n.encode());
    expect(back['1.0.0-beta'], isNull);
    expect([back['1.0.13-beta']!.number, back['1.0.13-beta']!.commit, back['1.0.13-beta']!.dirty], [14, 'c13', true]);
  });

  group('만들기', () {
    late Directory dir;
    late _Runner runner;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dir = await makeRepo('beta_number');
      File('${dir.path}/pubspec.yaml').writeAsStringSync('name: app\nversion: 2.0.1+1\n');
      File('${dir.path}/.gitignore').writeAsStringSync('build/\n');
      await git(dir.path, ['add', '-A']);
      await git(dir.path, ['commit', '-m', 'feat: app']);
      runner = _Runner();
      runner.onBuild = () => File('${dir.path}/build/macos/Build/Products/Release/App.app/app')
        ..createSync(recursive: true)
        ..writeAsStringSync('built');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    BetaController open([String? path]) {
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false, watchPubspec: false)
        ..update(
          FlutterProject(
            path: path ?? dir.path,
            name: 'app',
            version: '2.0.1+1',
            hasIos: false,
            hasAndroid: false,
            hasMacos: true,
            macosAppName: 'App',
          ),
          const BuildOptions(),
        );
      addTearDown(c.dispose);
      return c;
    }

    Future<void> commit(String text) async {
      File('${dir.path}/a.txt').writeAsStringSync(text);
      await git(dir.path, ['commit', '-am', text]);
    }

    test('새 커밋마다 오르고, 실패한 빌드는 번호를 쓰지 않는다', () async {
      final c = open();
      await c.start();
      expect(c.output, contains('-2.0.1-beta.1+'));
      expect([c.facts!.number, c.facts!.last!.number, c.facts!.commitsSinceLast], [1, 1, 0]);

      await commit('one');
      await commit('two');
      await c.refresh();
      expect([c.facts!.number, c.facts!.last!.number, c.facts!.commitsSinceLast], [2, 1, 2]);
      runner.buildExit = 1;
      await c.start();
      expect(c.output, isNull);
      runner.buildExit = 0;
      await c.start();
      expect(c.output, contains('-2.0.1-beta.2+'));

      // 커밋하지 않은 변경은 매번 다르다고 본다.
      File('${dir.path}/a.txt').writeAsStringSync('dirty');
      await c.start();
      expect(c.output, allOf(contains('beta.3+'), contains('.dirty')));
      await c.start();
      expect(c.output, contains('beta.4+'));
    });

    test('마지막 베타의 커밋을 적는다. 실패한 빌드는 적지 않는다', () async {
      final c = open();
      expect(await c.lastBeta(), isNull);
      await c.start();
      final made = (await c.lastBeta())!;
      expect([made.label, made.commit, made.dirty], ['2.0.1-beta.1', c.facts!.commit, false]);
      await commit('one');
      runner.buildExit = 1;
      await c.start();
      expect((await c.lastBeta())!.commit, made.commit);
    });

    test('직접 고친 번호에서 이어지고, worktree 와 번호를 함께 쓴다', () async {
      final c = open();
      await c.refresh();
      await c.setNumber(7);
      expect(c.facts!.version.full, contains('beta.7+'));
      await c.start();
      expect(c.output, contains('beta.7+'));

      final tree = '${dir.path}/build/tree';
      await git(dir.path, ['worktree', 'add', '-q', '-b', 'other', tree]);
      File('$tree/a.txt').writeAsStringSync('other');
      await git(tree, ['commit', '-am', 'other']);
      final d = open(tree);
      await d.refresh();
      expect([d.facts!.number, d.facts!.last!.number], [8, 7]);
    });

    test('같은 커밋의 빌드는 다시 쓰고, 달라진 것이 있으면 새로 빌드한다', () async {
      final c = open();
      await c.start();
      expect(runner.ran.where((a) => a == 'flutter'), hasLength(1));
      expect(c.canReuseBuild, isTrue);
      // 방금 돌린 단계는 빌드까지 그대로 보인다.
      expect(c.shownSteps.first.kind, BetaStepKind.build);

      await c.start();
      expect(c.output, contains('beta.1+'));
      expect(runner.ran.where((a) => a == 'flutter'), hasLength(1));

      c.setReuseBuild(false);
      expect(c.shownSteps.first.kind, BetaStepKind.build);
      await c.start();
      expect(runner.ran.where((a) => a == 'flutter'), hasLength(2));
      c.setReuseBuild(true);

      // 다른 빌드가 덮어썼다.
      File('${dir.path}/build/macos/Build/Products/Release/App.app/app').writeAsStringSync('something else');
      await c.refresh();
      expect(c.canReuseBuild, isFalse);
      await c.start();
      expect(c.canReuseBuild, isTrue);

      // 새 파일 하나만 있어도 커밋 그대로가 아니다.
      File('${dir.path}/new.txt').writeAsStringSync('');
      await c.refresh();
      expect(c.canReuseBuild, isFalse);
    });

    test('빌드하는 동안 고친 파일이 있으면 그 빌드는 다시 쓰지 않는다', () async {
      final build = runner.onBuild!;
      runner.onBuild = () {
        build();
        File('${dir.path}/a.txt').writeAsStringSync('edited while building');
      };
      final c = open();
      await c.start();
      await git(dir.path, ['checkout', '--', 'a.txt']);
      await c.refresh();
      expect(c.canReuseBuild, isFalse);
    });

    test('서명된 빌드는 서명하지 않는 베타에 쓰지 않고, 묶음은 프로젝트마다 기억한다', () async {
      runner.identity = '"Developer ID Application: Me (T)"';
      final c = open();
      await c.refresh();
      expect([c.canChoosePreset, c.preset], [true, BetaPreset.share]);
      await c.start();
      expect(c.canReuseBuild, isTrue);
      c.setPreset(BetaPreset.quick);
      expect([c.preset, c.sign, c.canReuseBuild], [BetaPreset.quick, false, false]);

      final again = open();
      await again.refresh();
      expect(again.preset, BetaPreset.quick);
      again.setPreset(BetaPreset.share);
      again.setNotarize(false);
      expect(again.preset, isNull);
    });
  }, skip: Platform.isMacOS ? false : 'macOS 묶음 만들기');
}

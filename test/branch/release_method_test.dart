// 릴리스 패키지를 만드는 곳: 로컬(`scripts/package.sh`)이 기본, GitHub CI는 선택.

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/git/tags.dart';
import 'package:daylight_taskbench/docks/branch/release/release_flow.dart';
import 'package:daylight_taskbench/docks/branch/release/repo_release_info.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../os_screen.dart';

void main() {
  late Directory tmp;
  late RepoController repo;

  void write(String path, String content) => File('${tmp.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('release_method');
    await Process.run('git', ['init', '-q', '-b', 'main'], workingDirectory: tmp.path);
    final runner = CommandRunner(log: CommandLog(), path: Platform.environment['PATH'] ?? '');
    repo = (await RepoController.open(runner, tmp.path)).$1!;
  });

  tearDown(() async {
    repo.dispose();
    deleteTemp(tmp);
  });

  const manual = '''
on:
  workflow_dispatch:
    inputs:
      publish:
        type: boolean
jobs:
''';

  test('a workflow with a publish input is a CI release workflow that does not run on tags', () {
    expect(hasPublishInput(manual), isTrue);
    expect(hasPublishInput('on:\n  workflow_dispatch:\njobs:\n  publish:\n'), isFalse);
    write('.github/workflows/release.yml', manual);
    final wf = detectReleaseWorkflows(tmp.path).single;
    expect((wf.onTags, wf.publishInput), (false, true));
  });

  test("this repository's workflow only runs by hand", () {
    final yaml = File('.github/workflows/release.yml').readAsStringSync();
    expect(parseWorkflowTriggers(yaml), (false, true));
    expect(hasPublishInput(yaml), isTrue);
  });

  test('local is the default, the CI choice is remembered per repository', () async {
    write('.github/workflows/release.yml', manual);
    write(packageScript, '#!/usr/bin/env bash\n');
    final flow = ReleaseFlow(repo, ghReady: true);
    await flow.runChecks();
    expect((flow.method, flow.ciMode, flow.ciStartsByHand), (ReleaseMethod.local, false, false));

    await flow.setMethod(ReleaseMethod.ci);
    flow.next = SemVer.tryParse('0.2.0');
    expect((flow.ciMode, flow.ciStartsByHand), (true, true));
    expect(flow.ciReleaseCommand, ['gh', 'workflow', 'run', 'release.yml', '--ref', 'v0.2.0', '-f', 'publish=true']);

    final again = ReleaseFlow(repo, ghReady: true);
    await again.runChecks();
    expect(again.method, ReleaseMethod.ci);
    flow.dispose();
    again.dispose();
  });

  test('without a package script CI is used; without either the app only creates the release', () async {
    final none = ReleaseFlow(repo, ghReady: true);
    await none.runChecks();
    expect((none.method, none.packagesLocally), (ReleaseMethod.local, false));

    write('.github/workflows/release.yml', 'on:\n  push:\n    tags: ["v*"]\n');
    final ci = ReleaseFlow(repo, ghReady: true);
    await ci.runChecks();
    expect((ci.method, ci.ciStartsByHand), (ReleaseMethod.ci, false));
    none.dispose();
    ci.dispose();
  });

  test('public repositories default to CI, private and unknown ones stay local', () {
    ReleaseMethod pick({bool? isPublic, ReleaseMethod? chosen, bool ci = true, bool script = true}) =>
        releaseMethodFor(ciAvailable: ci, packageScriptFound: script, chosen: chosen, isPublic: isPublic);
    expect(pick(isPublic: true), ReleaseMethod.ci);
    expect(pick(isPublic: false), ReleaseMethod.local);
    expect(pick(), ReleaseMethod.local);
    // 사용자가 고른 것이 공개 여부보다 앞선다.
    expect(pick(isPublic: true, chosen: ReleaseMethod.local), ReleaseMethod.local);
    expect(pick(isPublic: false, chosen: ReleaseMethod.ci), ReleaseMethod.ci);
    // 워크플로가 없으면 공개 저장소도 로컬, 스크립트가 없으면 비공개도 CI.
    expect(pick(isPublic: true, ci: false), ReleaseMethod.local);
    expect(pick(isPublic: false, script: false), ReleaseMethod.ci);
  });

  test('a resumed release keeps the visibility it started with', () async {
    write('.github/workflows/release.yml', manual);
    write(packageScript, '#!/usr/bin/env bash');
    SharedPreferences.setMockInitialValues({
      'release_flow:${repo.root}': '{"step":"tag","next":"0.2.0","direct":true,"public":true}',
    });
    final flow = ReleaseFlow(repo, ghReady: false);
    expect(await flow.resume(), isTrue);
    expect((flow.isPublic, flow.method, flow.ciStartsByHand), (true, ReleaseMethod.ci, true));
    flow.dispose();
  });

  test('package.sh --check: missing items come with their commands', () async {
    final items = parsePrerequisites('[ok] flutter\r\n[warn] python\nnoise\n[missing] create-dmg | brew install create-dmg\n');
    expect(items.map((t) => (t.id, t.ok, t.missing, t.command)), [
      ('flutter', true, false, null),
      ('python', false, false, null),
      ('create-dmg', false, true, 'brew install create-dmg'),
    ]);

    // 점검을 모르는 스크립트는 실행하지 않는다 — 빌드가 시작될 수 있다.
    write(packageScript, 'touch ran\n');
    final flow = ReleaseFlow(repo, ghReady: true);
    await flow.checkTools();
    expect((flow.tools, File('${tmp.path}/ran').existsSync()), (null, false));

    write(packageScript, 'if [ "\$1" = --check ]; then echo "[missing] notary | store"; exit 1; fi\n');
    await flow.checkTools();
    expect(flow.tools!.single.id, 'notary');
    flow.dispose();
  });

  test("this repository's package.sh knows --check", () {
    expect(canCheckTools(Directory.current.path), isTrue);
  });

  test('local packaging: draft release, then the script uploads', () async {
    // 실패했다가 성공하는 가짜 스크립트.
    write(packageScript, 'if [ -f ok ]; then echo "uploaded \$2"; else echo "no certificate" >&2; exit 1; fi\n');
    await Process.run('git', ['remote', 'add', 'origin', 'https://github.com/o/r.git'], workingDirectory: tmp.path);
    await repo.refresh();
    final flow = ReleaseFlow(repo, ghReady: true)
      ..packageScriptFound = true
      ..next = SemVer.tryParse('0.2.0');
    expect(flow.packagesLocally, isTrue);
    expect(flow.releaseCreateCommand, contains('--draft'));
    expect(flow.packageCommand, ['bash', 'scripts/package.sh', '--upload', 'v0.2.0']);

    expect((await flow.buildPackage()).ok, isFalse);
    expect(flow.failedLog, contains('no certificate'));
    expect((flow.packaged, flow.packaging), (false, false));
    flow.dispose();
  });
}

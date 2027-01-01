// 정식 · 베타 · RC 로 공개하기: 번호를 잇고, 담길 커밋을 맞게 모은다 (docs/RELEASE_WIZARD.md 3단계).

import 'dart:io';

import 'package:daylight_taskbench/docks/branch/release/release_flow.dart';
import 'package:daylight_taskbench/docks/branch/release/version_files.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../os_screen.dart';
import '../test_support.dart';
import 'helpers/fake_github.dart';

void main() {
  late Directory dir;
  late RepoController repo;
  late ReleaseFlow flow;

  Future<void> commit(String file, String content, String message) async {
    File('${dir.path}/$file').writeAsStringSync(content);
    await git(dir.path, ['add', '-A']);
    await git(dir.path, ['commit', '-q', '-m', message]);
  }

  Future<void> publish(String version, String tag) async {
    await commit('pubspec.yaml', 'name: x\nversion: $version\n', 'chore(release): $tag');
    await git(dir.path, ['tag', '-a', tag, '-m', tag]);
    await git(dir.path, ['push', '-q', 'origin', 'main', tag]);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = await makeRepo('channel');
    final remote = '${dir.path}/.git/remote.git';
    await git(dir.path, ['init', '-q', '--bare', '-b', 'main', remote]);
    await git(dir.path, ['remote', 'add', 'origin', remote]);
    await git(dir.path, ['push', '-q', '-u', 'origin', 'main']);
    await publish('1.0.0+1', 'v1.0.0');
    await commit('b.txt', 'b', 'feat: b');
    await git(dir.path, ['push', '-q']);
    repo = (await RepoController.open(FakeGitHub(bare: remote), dir.path)).$1!;
    flow = ReleaseFlow(repo, ghReady: true);
    await flow.runChecks();
    flow.proceedToVersion();
  });

  tearDown(() {
    flow.dispose();
    repo.dispose();
    deleteTemp(dir);
  });

  test('올림 크기는 그대로 두고 번호를 붙이며, 이 컴퓨터의 베타보다 낮아지지 않는다', () async {
    expect(flow.next!.name, '1.1.0');
    await flow.setChannel(ReleaseChannel.beta);
    expect(flow.next.toString(), '1.1.0-beta.1+2');
    flow.lastLocalBeta = (series) async => series == '1.1.0-beta' ? 4 : 0;
    await flow.setChannel(ReleaseChannel.beta);
    expect(flow.next!.name, '1.1.0-beta.5');
    // RC 는 로컬 베타 번호와 상관없다.
    await flow.setChannel(ReleaseChannel.rc);
    expect(flow.next!.name, '1.1.0-rc.1');
    flow.chooseKind(BumpKind.major);
    expect(flow.next!.name, '2.0.0-rc.1');
    await flow.setChannel(ReleaseChannel.stable);
    expect(flow.next!.name, '2.0.0');
  });

  test('프리릴리스 다음: 번호를 잇고, 정식은 마지막 정식부터의 커밋을 모두 담는다', () async {
    await publish('1.1.0-beta.1+2', 'v1.1.0-beta.1');
    await repo.refresh();
    await flow.cancel();
    await flow.runChecks();
    // 새 커밋이 없어도 정식으로 올릴 수 있다.
    expect(flow.lastTag, 'v1.1.0-beta.1');
    expect(flow.newReleaseCommits, isEmpty);
    expect(flow.checks[ReleaseCheck.hasChanges], isTrue);
    flow.proceedToVersion();
    expect(flow.next!.name, '1.1.0');
    expect(flow.baseTag, 'v1.0.0');
    expect(flow.releaseCommits.map((c) => c.subject), ['feat: b']);

    await commit('c.txt', 'c', 'fix: c');
    await git(dir.path, ['push', '-q']);
    await flow.runChecks();
    await flow.setChannel(ReleaseChannel.beta);
    expect(flow.next!.name, '1.1.0-beta.2');
    expect(flow.baseTag, 'v1.1.0-beta.1');
    expect(flow.releaseCommits.map((c) => c.subject), ['fix: c']);
    await flow.setChannel(ReleaseChannel.stable);
    expect(flow.releaseCommits.map((c) => c.subject), ['fix: c', 'feat: b']);
  });

  test('이어서 열면 베타로 공개하던 것을 기억한다', () async {
    await flow.setChannel(ReleaseChannel.beta);
    expect((await flow.createReleaseCommit()).ok, isTrue);
    final again = ReleaseFlow(repo, ghReady: true);
    addTearDown(again.dispose);
    expect(await again.resume(), isTrue);
    expect((again.step, again.channel, again.next!.name), (ReleaseStep.pr, ReleaseChannel.beta, '1.1.0-beta.1'));
  });
}

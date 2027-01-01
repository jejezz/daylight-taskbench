// 릴리스가 막힌 곳의 이유와 해결 (docs/RELEASE_WIZARD.md §4). 실제 git 저장소를 쓴다.

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/git/commands.dart';
import 'package:daylight_taskbench/docks/branch/git/tags.dart';
import 'package:daylight_taskbench/docks/branch/github/models.dart';
import 'package:daylight_taskbench/docks/branch/release/release_flow.dart';
import 'package:daylight_taskbench/docks/branch/release/repo_release_info.dart';
import 'package:daylight_taskbench/docks/branch/repo/environment.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_prefs.dart';
import 'package:daylight_taskbench/docks/branch/ui/repo_scope.dart';
import 'package:daylight_taskbench/docks/branch/ui/services.dart';
import 'package:daylight_taskbench/docks/branch/ui/tabs/release_tab.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../os_screen.dart';

late Directory tmp;
late CommandRunner runner;

Future<void> git(String cwd, List<String> args) async {
  final r = await Process.run('git', args, workingDirectory: cwd);
  if (r.exitCode != 0) fail('git ${args.join(' ')}: ${r.stderr}');
}

Future<void> commitFile(String dir, String file, String content, String message) async {
  File('$dir/$file').writeAsStringSync(content);
  await git(dir, ['add', '-A']);
  await git(dir, ['commit', '-q', '-m', message]);
}

Future<RepoController> setUpRepo() async {
  await git(tmp.path, ['init', '-q', '--bare', '-b', 'main', 'remote.git']);
  await git(tmp.path, ['clone', '-q', '--config', 'core.autocrlf=false', 'remote.git', 'a']);
  final dir = '${tmp.path}/a';
  for (final c in [
    ['user.email', 't@example.com'],
    ['user.name', 'Test'],
    ['commit.gpgsign', 'false'],
    ['tag.gpgsign', 'false'],
  ]) {
    await git(dir, ['config', ...c]);
  }
  await commitFile(dir, 'pubspec.yaml', 'name: x\nversion: 0.1.0+3\n', 'chore: init');
  await git(dir, ['push', '-q', '-u', 'origin', 'main']);
  await git(dir, ['remote', 'set-head', 'origin', '--auto']);
  await git(dir, ['tag', 'v0.1.0']);
  final (repo, _) = await RepoController.open(runner, dir);
  return repo!;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('release_unblock');
    runner = CommandRunner(log: CommandLog(), path: Platform.environment['PATH'] ?? '');
  });
  tearDown(() => deleteTemp(tmp));

  test('no commits to release: names the branch that has them', () async {
    final repo = await setUpRepo();
    final dir = repo.root;
    final flow = ReleaseFlow(repo, ghReady: false);
    await flow.runChecks();
    expect(flow.checks[ReleaseCheck.hasChanges], isFalse);
    expect(flow.waiting, isNull);

    await git(dir, ['switch', '-q', '-c', 'staging']);
    await commitFile(dir, 'a.txt', 'a\n', 'feat: a');
    await commitFile(dir, 'a.txt', 'b\n', 'feat: b');
    await git(dir, ['push', '-q', '-u', 'origin', 'staging']);
    await git(dir, ['switch', '-q', 'main']);
    await flow.runChecks();
    expect([flow.waiting!.name, flow.waiting!.ref, flow.waiting!.count], ['staging', 'staging', 2]);

    // 로컬에 없고 원격에만 있어도 찾는다.
    await git(dir, ['branch', '-q', '-D', 'staging']);
    await flow.runChecks();
    expect([flow.waiting!.name, flow.waiting!.ref], ['staging', 'origin/staging']);

    // squash로 병합되어 내용이 같으면 남은 일이 아니다. 릴리스할 커밋이 생기면 더 찾지 않는다.
    await git(dir, ['merge', '-q', '--squash', 'origin/staging']);
    await git(dir, ['commit', '-q', '-m', 'feat: squashed']);
    await git(dir, ['push', '-q']);
    await git(dir, ['tag', 'v0.2.0']);
    await flow.runChecks();
    expect(flow.releaseCommits, isEmpty);
    expect(flow.waiting, isNull);
    await commitFile(dir, 'c.txt', 'c\n', 'fix: c');
    await git(dir, ['push', '-q']);
    await flow.runChecks();
    expect(flow.checks[ReleaseCheck.hasChanges], isTrue);
    expect(flow.waiting, isNull);
    flow.dispose();
    repo.dispose();
  });

  test('the tag is taken: tells local from remote, and picks the next free version', () async {
    final repo = await setUpRepo();
    final flow = ReleaseFlow(repo, ghReady: false)
      ..next = SemVer.tryParse('0.1.0+3')
      ..step = ReleaseStep.tag;
    // 원격을 아직 읽지 않았으면 "이 컴퓨터에만"이라고 하지 않는다.
    expect(flow.tagOnlyLocal, isFalse);
    await flow.runTagChecks();
    expect(flow.tagChecks[TagCheck.tagFree], isFalse);
    expect([flow.tagOnRemote, flow.tagOnlyLocal], [false, true]);

    await repo.execute(GitCommands.pushTags('origin', ['v0.1.0']));
    await git(repo.root, ['tag', 'v0.1.1']);
    await flow.runTagChecks();
    expect([flow.tagOnRemote, flow.tagOnlyLocal], [true, false]);

    await flow.backToNextVersion();
    expect(flow.step, ReleaseStep.version);
    expect(flow.next.toString(), '0.1.2+4');
    flow.dispose();
    repo.dispose();
  });

  test('CI failures: known reasons', () {
    expect(explainCiFailure('Error: HTTP status code: 401. Invalid credentials.'), CiFailure.notary);
    expect(explainCiFailure('  status: Invalid\n'), CiFailure.notary);
    expect(explainCiFailure('security: SecKeychainItemImport: MAC verification failed during PKCS12 import'), CiFailure.signing);
    expect(explainCiFailure('##[error]Untranslated messages:\n{"en":["a"]}'), CiFailure.untranslated);
    expect(explainCiFailure('Some tests failed.'), isNull);
    expect(explainCiFailure(''), isNull);
  });

  Future<void> pump(WidgetTester tester, RepoController repo, ReleaseFlow flow, {VoidCallback? onShowPrs}) async {
    final services = await tester.runAsync(() async => AppServices(runner: runner, prefs: await RepoPrefs.load()));
    tester.view.physicalSize = const Size(380, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ServicesScope(
      services: services!,
      child: MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RepoScope(
            repo: repo,
            environment: const EnvironmentStatus(gitVersion: '2.50.1', checked: true),
            child: ReleaseTab(flow: flow, onShowChanges: () {}, onShowPrs: onShowPrs),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('blocked steps show a reason and a way out', (tester) async {
    final repo = (await tester.runAsync(setUpRepo))!;
    final flow = ReleaseFlow(repo, ghReady: true);
    addTearDown(repo.dispose);
    addTearDown(flow.dispose);

    flow
      ..lastTag = 'v0.1.0'
      ..waiting = const WaitingBranch(name: 'staging', ref: 'staging', count: 5, prNumber: 7, prUrl: 'https://x/7')
      ..checks.addAll({for (final c in ReleaseCheck.values) c: c != ReleaseCheck.hasChanges});
    await pump(tester, repo, flow);
    expect(find.textContaining('staging의 커밋 5개가 아직 main에 없습니다. PR #7'), findsOneWidget);

    // 충돌한 PR: 릴리스 탭에서도 이유를 말하고 PR 탭으로 보낸다.
    var shown = false;
    flow
      ..next = SemVer.tryParse('0.2.0+4')
      ..step = ReleaseStep.merge
      ..pr = PullRequest.parse('{"number":12,"title":"t","url":"u","state":"OPEN","isDraft":false,'
          '"mergeable":"CONFLICTING","mergeStateStatus":"DIRTY","headRefName":"release/v0.2.0","baseRefName":"main"}');
    await pump(tester, repo, flow, onShowPrs: () => shown = true);
    expect(find.textContaining('충돌이 있습니다'), findsOneWidget);
    await tester.tap(find.text('PR 탭에서 보기'));
    expect(shown, isTrue);

    // 이미 쓴 태그.
    repo.remoteTagNames = {};
    flow
      ..next = SemVer.tryParse('0.1.0+3')
      ..step = ReleaseStep.tag
      ..tagChecks.addAll({for (final c in TagCheck.values) c: c != TagCheck.tagFree});
    await pump(tester, repo, flow);
    expect(find.text('다음 버전으로'), findsOneWidget);
    expect(find.text('이 컴퓨터의 태그 지우기'), findsOneWidget);
    repo.remoteTagNames = {'v0.1.0'};
    await pump(tester, repo, flow);
    expect(find.text('이 컴퓨터의 태그 지우기'), findsNothing);

    // CI가 시작되지 않는다.
    flow
      ..workflow = const ReleaseWorkflow(file: 'release.yml', onTags: true, dispatch: true)
      ..step = ReleaseStep.ci
      ..ciWaitingSince = DateTime.now();
    await pump(tester, repo, flow);
    expect(find.textContaining('2분이 지나도'), findsNothing);
    flow.ciWaitingSince = DateTime.now().subtract(const Duration(minutes: 3));
    await pump(tester, repo, flow);
    expect(find.textContaining('2분이 지나도'), findsOneWidget);

    flow
      ..run = WorkflowRun.parse('{"databaseId":2,"workflowName":"Release","status":"completed","conclusion":"failure","url":"u","jobs":[]}')
      ..failedLog = 'Error: HTTP status code: 401.';
    await pump(tester, repo, flow);
    expect(find.textContaining('APPLE_ID_PASSWORD'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the switch button fetches a default branch that is only on the remote', (tester) async {
    final repo = (await tester.runAsync(() async {
      final repo = await setUpRepo();
      await git(repo.root, ['switch', '-q', '-c', 'work']);
      await git(repo.root, ['branch', '-q', '-D', 'main']);
      await repo.refresh();
      return repo;
    }))!;
    final flow = ReleaseFlow(repo, ghReady: false)..direct = true;
    addTearDown(repo.dispose);
    addTearDown(flow.dispose);
    flow.checks.addAll({for (final c in ReleaseCheck.values) c: c != ReleaseCheck.onDefaultBranch});
    await pump(tester, repo, flow);
    // git을 실제로 실행하므로 진짜 시계 안에서 누른다.
    await tester.runAsync(() => tester.tap(find.text('전환')));
    for (var i = 0; i < 40 && flow.checks[ReleaseCheck.onDefaultBranch] != true; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    expect(repo.status.head, 'main');
    expect(flow.checks[ReleaseCheck.onDefaultBranch], isTrue);
    await tester.pump(const Duration(seconds: 10));
  });
}

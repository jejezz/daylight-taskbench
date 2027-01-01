// 위저드에서 정식 릴리스 끝까지 (docs/RELEASE_WIZARD.md 3단계): staging → PR → 병합 → 점검 → 버전(베타) → PR → 병합 → 태그 → 완료.
// git은 진짜 로컬 원격을 쓰고 gh만 가짜다.

import 'dart:io';

import 'package:daylight_taskbench/docks/branch/branch_dock.dart';
import 'package:daylight_taskbench/docks/branch/release/release_flow.dart';
import 'package:daylight_taskbench/docks/branch/repo/environment.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/ui/shell/make/make_flow.dart';
import 'package:daylight_taskbench/ui/shell/make/make_panel.dart';
import 'package:daylight_taskbench/ui/shell/make/make_records.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'branch/helpers/fake_github.dart';
import 'os_screen.dart';
import 'test_support.dart';

/// 지정하면 단계마다 그림을 남긴다: `--dart-define=OUT=<폴더>`.
const _out = String.fromEnvironment('OUT');

void main() {
  testWidgets('staging에서 시작해 베타를 공개하고 태그까지 간다', (tester) async {
    tester.view.physicalSize = const Size(440, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late Directory dir;
    late Workspace ws;
    late FakeGitHub github;
    await tester.runAsync(() async {
      if (_out.isNotEmpty) {
        for (final (family, file) in [
          ('GowunDodum', 'assets/fonts/GowunDodum-Regular.ttf'),
          ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
        ]) {
          await (FontLoader(family)..addFont(rootBundle.load(file))).load();
        }
      }
      SharedPreferences.setMockInitialValues({});
      dir = await makeRepo('release');
      final remote = '${dir.path}/.git/remote.git';
      Directory('${dir.path}/.github/workflows').createSync(recursive: true);
      File('${dir.path}/.github/workflows/release.yml').writeAsStringSync("on:\n  push:\n    tags:\n      - 'v*'\n");
      File('${dir.path}/pubspec.yaml').writeAsStringSync('name: x\nversion: 1.0.0+1\n');
      for (final args in [
        ['config', 'user.name', 't'],
        ['config', 'user.email', 't@t'],
        ['config', 'commit.gpgsign', 'false'],
        ['config', 'tag.gpgsign', 'false'],
        ['add', '-A'],
        ['commit', '-q', '-m', 'chore: setup'],
        ['tag', '-a', 'v1.0.0', '-m', 'v1.0.0'],
        ['init', '-q', '--bare', '-b', 'main', remote],
        ['remote', 'add', 'origin', remote],
        ['push', '-q', '-u', 'origin', 'main', 'v1.0.0'],
        ['remote', 'set-head', 'origin', 'main'],
        ['switch', '-q', '-c', 'staging'],
      ]) {
        await git(dir.path, args);
      }
      File('${dir.path}/b.txt').writeAsStringSync('b');
      await git(dir.path, ['add', '-A']);
      await git(dir.path, ['commit', '-q', '-m', 'feat: b']);
      await git(dir.path, ['push', '-q', '-u', 'origin', 'staging']);
      github = FakeGitHub(bare: remote);
      ws = Workspace(
        runner: github,
        prefs: await SharedPreferences.getInstance(),
        environment: const EnvironmentStatus(
          gitVersion: '2.50.0',
          ghVersion: '2.90.0',
          ghLogins: {'github.com': 'example'},
          checked: true,
        ),
      );
      await ws.open(dir.path);
    });
    final make = MakeFlow(ws);
    final dock = BranchDock()..attach(ws);
    final records = MakeRecords(ws, const []);
    addTearDown(() => tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox());
      make.dispose();
      dock.dispose();
      records.dispose();
      ws.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      deleteTemp(dir);
    }));
    final boundary = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => RepaintBoundary(key: boundary, child: child),
        home: Scaffold(
          body: MakePanel(
            flow: make,
            records: records,
            workspace: ws,
            runners: const [],
            runnerId: null,
            onRunner: (_) {},
            onShowRunner: (_) {},
            git: dock,
            onGitTab: (_) {},
          ),
        ),
      ),
    );

    Future<void> until(bool Function() done, String what) async {
      for (var i = 0; i < 150; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(milliseconds: 100));
        if (done() && !(ws.repo?.busy ?? false)) return;
      }
      fail('기다렸지만 오지 않았다: $what');
    }

    var shot = 0;
    Future<void> capture(String name) async {
      expect(tester.takeException(), isNull, reason: name);
      if (_out.isEmpty) return;
      tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first).clearSnackBars();
      await tester.pump(const Duration(milliseconds: 300));
      final n = ++shot;
      await captureTo(tester, boundary, '$_out/release_${n}_$name.png');
    }

    Future<void> tap(Finder f) async {
      // 완료 알림이 아래쪽 단추를 덮지 않게 걷고, 시트·대화상자가 다 올라온 뒤에 누른다.
      tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first).clearSnackBars();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.runAsync(() => tester.tap(f));
      await tester.pump(const Duration(milliseconds: 300));
    }

    bool shows(String text) => find.textContaining(text).evaluate().isNotEmpty;
    ReleaseFlow flow() => dock.flow!;

    // ① staging에 남은 커밋 → PR → 병합
    await until(() => shows('staging의 커밋 1개가 아직 main에 없습니다'), 'main에 없는 커밋');
    await capture('gap');
    await tap(find.text('staging → main PR 만들기'));
    await until(() => find.widgetWithText(FilledButton, 'PR 만들기').evaluate().isNotEmpty, 'PR 시트');
    await tap(find.widgetWithText(FilledButton, 'PR 만들기'));
    await until(() => shows('먼저 이 PR을 병합하세요'), 'PR 카드');
    await capture('gap_pr');
    await tap(find.widgetWithText(FilledButton, '병합하기'));
    // 병합하면 main으로 옮겨 가고, 더 할 일이 없어 안내도 사라진다.
    await until(() => ws.repo!.status.head == 'main' && !shows('아직 main에 없습니다'), '병합 뒤');
    // 계속 쓰는 브랜치라 지우지 않는다.
    expect(github.gh.where((c) => c.startsWith('gh pr merge')), ['gh pr merge 1 --merge']);

    // ② 점검 → 버전
    await tap(find.byKey(const ValueKey('make.next')));
    await until(() => flow().checksPassed, '점검 통과: ${flow().checks}');
    await capture('check');
    await tap(find.widgetWithText(FilledButton, '다음'));
    await until(() => flow().step == ReleaseStep.version, '버전 단계');
    expect(flow().next!.name, '1.1.0');
    await tap(find.text('베타'));
    await until(() => flow().next!.name == '1.1.0-beta.1', '베타 번호');
    await capture('version');
    await tap(find.widgetWithText(FilledButton, '릴리스 브랜치 만들고 커밋'));
    await until(() => flow().step == ReleaseStep.pr, '릴리스 커밋');

    // 돌아가도 이어서 할 수 있다.
    await tap(find.byKey(const ValueKey('make.back')));
    expect(shows('v1.1.0-beta.1 릴리스가 진행 중입니다'), isTrue);
    await capture('resume');
    await tap(find.byKey(const ValueKey('make.next')));

    // ③·④ PR과 병합 → ⑤ 태그
    await tap(find.widgetWithText(FilledButton, 'push하고 PR 만들기'));
    await until(() => flow().step == ReleaseStep.merge, '릴리스 PR');
    await capture('merge');
    await tap(find.widgetWithText(FilledButton, '병합하기'));
    await until(() => flow().step == ReleaseStep.tag && flow().tagChecksPassed, '태그 전 점검');
    await capture('tag');
    await tap(find.widgetWithText(FilledButton, '태그 달고 push'));
    expect(shows('프리릴리스로 공개되고'), isTrue);
    await capture('tag_confirm');
    await tap(find.widgetWithText(FilledButton, '태그 달고 push').last);
    await until(() => flow().step == ReleaseStep.ci, 'CI 단계');
    final tags = await tester.runAsync(
      () => Process.run('git', ['--git-dir=${github.bare}', 'tag', '-l'], workingDirectory: dir.path),
    );
    expect('${tags!.stdout}'.trim().split('\n'), ['v1.0.0', 'v1.1.0-beta.1']);

    // ⑥ 워크플로가 정식으로 올렸으면 알리고 고친다.
    await tester.runAsync(flow().poll);
    await until(() => flow().step == ReleaseStep.done, '완료');
    expect(shows('정식 릴리스로 올라갔습니다'), isTrue);
    await capture('done');
    await tap(find.text('프리릴리스로 바꾸기'));
    await until(() => !flow().publishedAsStable, '프리릴리스 표시');
    await tap(find.text('닫기'));
    await until(() => make.step == MakeStep.choose, '첫 화면');
    expect(tester.takeException(), isNull);
  });
}

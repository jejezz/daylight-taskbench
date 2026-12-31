import 'dart:io';

import 'package:daylight_taskbench/app_identity.dart';
import 'package:daylight_taskbench/docks/branch/branch_dock.dart';
import 'package:daylight_taskbench/docks/dock_module.dart';
import 'package:daylight_taskbench/docks/flutty/flutty_dock.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/settings/app_settings.dart';
import 'package:daylight_taskbench/settings/system_fonts.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:daylight_taskbench/ui/shell/shared_bar.dart';
import 'package:daylight_taskbench/ui/shell/taskbench_shell.dart';
import 'package:daylight_taskbench/ui/style/status_pill.dart';
import 'package:daylight_taskbench/workspace/git_state.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support.dart';

Future<(Workspace, FakeGitStateSource, List<DockModule>)> _pump(WidgetTester tester, {Size size = const Size(440, 960), bool open = true, String? dir}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final settings = await AppSettings.load();
  final ws = await makeWorkspace();
  final source = FakeGitStateSource(GitState(root: dir ?? '/r', branch: 'main', sha: 'aaaaaaa1', upstream: 'origin/main', ahead: 2, changedCount: 3));
  final docks = <DockModule>[BranchDock(), FluttyDock()];
  if (open) ws.attachForTest(source, selectedDir: dir);
  await tester.pumpWidget(AppSettingsScope(
    settings: settings,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: TaskbenchShell(workspace: ws, docks: docks, onAbout: () {}, panels: PanelLayout(await SharedPreferences.getInstance())),
    ),
  ));
  await tester.pumpAndSettle();
  return (ws, source, docks);
}

void main() {
  flutterDockTests();
  githubAdminShellTests();
  testWidgets('저장소가 안 열렸으면 시작 화면만 보이고 아코디언·브랜치 줄은 없다 (§1.0)', (tester) async {
    await _pump(tester, open: false);
    expect(find.text('저장소를 열어 시작하세요'), findsOneWidget);
    expect(find.text('Git & GitHub'), findsNothing);
  });

  testWidgets('열리면 공유 영역(디렉터리·브랜치)과 Branch 칸이 보인다 (§1.1)', (tester) async {
    await _pump(tester);
    expect(find.text('R'), findsWidgets); // 디렉터리 이름
    expect(find.text('main'), findsOneWidget); // 브랜치 칩
    expect(find.text('↑2'), findsOneWidget); // 공유 줄에만 (칸 제목 요약은 "다음 행동")
    expect(find.text('Push ↑2 가능'), findsOneWidget);
    // "편집기에서 열기"·"항상 위에 표시" 단추는 없앴다 (결정 27)
    expect(find.byIcon(Icons.description_outlined), findsNothing);
    expect(find.byIcon(Icons.push_pin_outlined), findsNothing);
    expect(find.text('Git & GitHub'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('프로젝트가 없으면 Flutty 자리에 Run 안내 칸이 서고, 제목을 누르면 펼쳐진다', (tester) async {
    await _pump(tester);
    expect(find.text('Flutter Runner'), findsNothing);
    expect(find.text('Run'), findsOneWidget);
    await tester.tap(find.text('Run'));
    await tester.pumpAndSettle();
    expect(find.text('실행할 프로젝트 없음'), findsWidgets);
  });

  testWidgets('브랜치가 바뀌면 공유 영역과 접힌 칸까지 한 번에 따라간다 (§1.10)', (tester) async {
    final (ws, source, docks) = await _pump(tester);
    final branch = docks.first as BranchDock;
    expect(find.text('main'), findsOneWidget);
    source.set(const GitState(root: '/r', branch: 'feature/login', sha: 'bbbbbbb2'));
    await tester.pumpAndSettle();
    expect(find.text('main'), findsNothing);
    expect(find.text('feature/login'), findsOneWidget);
    expect(branch.received, hasLength(1)); // 칸은 신호를 한 번 받았다
    expect(ws.git?.branch, 'feature/login');
    // 병합이 시작되면 pill 이 danger 로 바뀐다
    source.set(const GitState(root: '/r', branch: 'feature/login', sha: 'bbbbbbb2', operation: RepoOperation.merging, conflictCount: 2));
    await tester.pumpAndSettle();
    expect(find.text('병합 중 · 충돌 2'), findsWidgets);
  });

  testWidgets('진행 중인 작업(cherry-pick·revert·rebase)도 공유 영역 pill 로 보인다', (tester) async {
    final (_, source, _) = await _pump(tester);
    source.set(const GitState(root: '/r', branch: 'main', sha: 'a', operation: RepoOperation.cherryPicking, conflictCount: 1));
    await tester.pumpAndSettle();
    expect(find.textContaining('cherry-pick 중'), findsWidgets);
    source.set(const GitState(root: '/r', branch: 'main', sha: 'a', operation: RepoOperation.reverting, conflictCount: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('되돌리는 중'), findsWidgets);
  });

  testWidgets('380×560(최소 창)에서 오버플로 없이 제목과 공유 영역이 모두 보인다 (§1.7)', (tester) async {
    await _pump(tester, size: const Size(380, 560));
    expect(tester.takeException(), isNull);
    expect(find.text('R'), findsWidgets);
    expect(find.text('Run'), findsOneWidget);
  });

  testWidgets('긴 브랜치 이름에도 디렉터리 바와 브랜치 줄이 넘치지 않는다', (tester) async {
    final (_, source, _) = await _pump(tester, size: const Size(380, 560));
    source.set(GitState(root: '/r', branch: 'feature/${'very-long-branch-name-' * 5}', sha: 'c'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byIcon(Icons.arrow_drop_down_rounded)).right, lessThanOrEqualTo(380));
  });

  testWidgets('최소 창(380)에서도 폴더 이름이 먼저 읽힌다: 아이콘 단추에 밀려 "andr…"로 잘리지 않는다', (tester) async {
    await _pump(tester, size: const Size(380, 560), dir: '/work/android_project_with_a_long_name');
    expect(tester.takeException(), isNull);
    final name = find.textContaining('ANDROID_PROJECT', findRichText: true);
    expect(name, findsOneWidget);
    // 이름이 차지하는 폭. 전에는 남는 폭을 Spacer 와 반씩 나눠 약 60px 만 받았다.
    // 확장 단추(32px)가 좁은 막대에도 보이게 되면서 이름 몫이 128px 로 줄었다 — 약 60px 이던 때보다는 충분히 크다.
    expect(tester.getSize(name).width, greaterThan(120));
  });

  for (final (width, stacked) in const [(380.0, true), (440.0, true), (1200.0, false)]) {
    testWidgets('앱 바에는 앱 이름, 그 아래 같은 크기의 대문자 폴더 이름 — 넓으면 브랜치와 한 줄, 좁으면 두 줄 (폭 $width)', (tester) async {
      await _pump(tester, size: Size(width, 700), dir: '/work/taskbench');
      final app = tester.getRect(find.text(AppIdentity.displayName));
      final folder = tester.getRect(find.byIcon(Icons.arrow_drop_down_rounded).first);
      final branch = tester.getRect(find.text('main'));
      expect(app.bottom, lessThanOrEqualTo(44));
      expect(folder.top, greaterThanOrEqualTo(44));
      final name = tester.renderObject<RenderParagraph>(find.descendant(
        of: find.byType(WorkspaceInfoBar),
        matching: find.textContaining('TASKBENCH', findRichText: true),
      ));
      expect(name.didExceedMaxLines, isFalse); // 이름은 잘리지 않는다
      double? size(InlineSpan span) {
        double? found;
        span.visitChildren((s) {
          if (s is TextSpan && s.text != null) found ??= s.style?.fontSize;
          return true;
        });
        return found;
      }

      expect(size(name.text), 16);
      expect(tester.widget<Text>(find.text(AppIdentity.displayName)).style?.fontSize, 16); // 앱 제목과 같다
      if (stacked) {
        expect(branch.top, greaterThanOrEqualTo(folder.bottom));
        expect(branch.left, lessThan(60));
      } else {
        expect((branch.center.dy - folder.center.dy).abs(), lessThan(3));
        expect(branch.left, greaterThan(width * 0.4));
      }
      final pill = find.byType(StatusPill).evaluate().map((e) => tester.getRect(find.byWidget(e.widget))).where((r) => r.top < (stacked ? 122 : 100));
      expect(pill.map((r) => r.right).reduce((a, b) => a > b ? a : b), greaterThan(width - 20)); // 오른쪽 끝에 붙는다
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('글자를 가장 크게 해도 최소 창의 공유 영역이 넘치지 않는다 (충돌 안내 포함)', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = AppSettings.maxTextScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ws = await makeWorkspace();
    final source = FakeGitStateSource(const GitState(root: '/work/long_project_name', branch: 'feature/long-branch', sha: 'a', upstream: 'o', ahead: 12, behind: 3, changedCount: 45));
    ws.attachForTest(source);
    for (final width in const [380.0, 440.0, 640.0]) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 300);
      addTearDown(tester.view.reset);
      for (final op in [RepoOperation.none, RepoOperation.merging, RepoOperation.cherryPicking]) {
        source.set(GitState(root: '/work/long_project_name', branch: 'feature/long-branch', sha: 'a', upstream: 'o', ahead: 12, behind: 3, changedCount: 45, operation: op, conflictCount: 2));
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(children: [
              WorkspaceBar(key: UniqueKey(), workspace: ws, onSettings: () {}, onAbout: () {}),
              WorkspaceInfoBar(key: UniqueKey(), workspace: ws, onOpenFolder: () {}, onOpenRecent: (_) {}),
            ]),
          ),
        ));
        expect(tester.takeException(), isNull, reason: '$width $op');
      }
    }
  });

  testWidgets('새로 고침 단추는 칸에 알리고 끝났다고 보인다', (tester) async {
    final (ws, _, _) = await _pump(tester);
    var requests = 0;
    final sub = ws.refreshRequests.listen((_) => requests++);
    addTearDown(sub.cancel);
    await tester.tap(find.byTooltip('새로 고침').first);
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(find.text('새로 고쳤습니다'), findsOneWidget);
  });

  testWidgets('기본 브랜치가 아니면 돌아가는 단추가 보이고, 누르면 전환한다', (tester) async {
    tester.view.physicalSize = const Size(380, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late Workspace ws;
    await tester.runAsync(() async {
      final r = await makeRepo('returnmain');
      addTearDown(() => r.deleteSync(recursive: true));
      await git(r.path, ['switch', '-c', 'feature/a-rather-long-branch-name']);
      ws = await makeWorkspace();
      await ws.open(r.path);
    });
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ListenableBuilder(
          listenable: ws,
          builder: (_, _) => WorkspaceInfoBar(workspace: ws, onOpenFolder: () {}, onOpenRecent: (_) {}),
        ),
      ),
    ));
    final button = find.byTooltip('main 브랜치로 돌아가기');
    expect(button, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      await tester.tap(button);
      for (var i = 0; i < 100 && (ws.git?.branch != 'main' || ws.repo!.busy); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();
    expect(ws.git?.branch, 'main');
    expect(button, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async => ws.dispose());
  });

  testWidgets('머리줄의 설정 단추로 연 창에도 언어 서버 칸이 있다 (터미널 설치 단추가 여기에 기댄다)', (tester) async {
    SystemFonts.instance.debugSet(['Segoe UI', 'Consolas']); // 실제 글꼴 조회(프로세스·타이머)를 막는다
    await _pump(tester, size: const Size(900, 700));
    await tester.tap(find.byTooltip('설정').first);
    await tester.pumpAndSettle();
    expect(find.text('언어 서버'), findsOneWidget);
  });

  for (final width in const [380.0, 900.0]) {
    testWidgets('GitHub 관리는 단추 줄이 아니라 폴더 메뉴에 있다 (폭 $width)', (tester) async {
      await _pump(tester, size: Size(width, 700));
      expect(find.byTooltip('GitHub 관리'), findsNothing);
      expect(find.byTooltip('새로 고침'), findsWidgets);
      await tester.tap(find.byIcon(Icons.arrow_drop_down_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('GitHub 관리'));
      await tester.pumpAndSettle();
      expect(find.text('저장 공간'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('끌어다 놓기 규칙: 파일만 → 안내, 비-git 폴더 → 열린 저장소 유지 (§1.11)', (tester) async {
    final (ws, _, _) = await _pump(tester);
    late DropResult r;
    await tester.runAsync(() async {
      final plain = await tempDir('dropplain');
      addTearDown(() => plain.deleteSync(recursive: true));
      File('${plain.path}/f.txt').writeAsStringSync('x');
      r = await ws.openDropped(['${plain.path}/f.txt']);
      expect(r.outcome, OpenOutcome.ignoredFiles);
      r = await ws.openDropped([plain.path]);
      expect(r.outcome, OpenOutcome.failed);
    });
    expect(ws.isOpen, isTrue);
  });
}

void flutterDockTests() {
  test('Flutty 칸: 고른 폴더에서 프로젝트를 찾고, 브랜치가 바뀌면 다시 찾는다 (§1.4·§1.10)', () async {
    final d = await tempDir('fluttydock');
    addTearDown(() => d.deleteSync(recursive: true));
    final ws = await makeWorkspace();
    final source = FakeGitStateSource(GitState(root: d.path, branch: 'main', sha: '1'));
    ws.attachForTest(source, selectedDir: d.path);
    final dock = FluttyDock()..attach(ws);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(dock.appliesTo(ws), isFalse); // 프로젝트 없음 → 칸이 안 보인다
    File('${d.path}/pubspec.yaml').writeAsStringSync('name: demo_app\nversion: 2.0.0+1\ndependencies:\n  flutter:\n    sdk: flutter\n');
    source.set(GitState(root: d.path, branch: 'feature', sha: '2')); // 브랜치 전환 → 재감지
    ws.headChanges.listen((c) => dock.onHeadChange(ws, c));
    source.set(GitState(root: d.path, branch: 'other', sha: '3'));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(dock.appliesTo(ws), isTrue);
    expect(dock.projects.single.name, 'demo_app');
    // 새로 고침도 다시 찾는다 — 밖에서 pubspec 이 바뀌어도 HEAD 는 그대로다.
    File('${d.path}/pubspec.yaml').writeAsStringSync('name: renamed_app\nversion: 2.0.0+1\ndependencies:\n  flutter:\n    sdk: flutter\n');
    ws.refreshRequests.listen((_) => dock.onRefresh(ws));
    await ws.refresh();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(dock.projects.single.name, 'renamed_app');
    dock.detach(ws);
    dock.dispose();
    ws.dispose();
  });
}

// 파일 끝에 덧붙인다: GitHub 관리 (docs/GITHUB_USAGE.md §3.1).
void githubAdminShellTests() {
  testWidgets('GitHub 관리는 저장소 없이도 열리고, 닫으면 원래 화면으로 돌아온다', (tester) async {
    await _pump(tester, open: false, size: const Size(960, 700));
    await tester.tap(find.text('GitHub 관리'));
    await tester.pumpAndSettle();
    expect(find.text('저장 공간'), findsOneWidget);
    await tester.tap(find.byTooltip('작업 화면으로 돌아가기 (Esc)'));
    await tester.pumpAndSettle();
    expect(find.text('저장소를 열어 시작하세요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

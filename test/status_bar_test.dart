// 창 아래 상태 막대 (docs/SIDEBAR_LAYOUT.md §2.10).

import 'dart:io';

import 'package:daylight_taskbench/docks/dock_module.dart';
import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/problems/problems_controller.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/theme/taskbench_style.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:daylight_taskbench/ui/shell/status_bar.dart';
import 'package:daylight_taskbench/workspace/git_state.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'terminal/helpers/fake_pty.dart';
import 'terminal/helpers/fake_shell_finder.dart';
import 'test_support.dart';

class _Runner extends DockModule {
  TaskbenchMood now = TaskbenchMood.idle;
  @override
  String get id => 'flutty';
  @override
  bool get isRunner => true;
  @override
  IconData get icon => Icons.play_arrow;
  @override
  String title(AppLocalizations l10n) => 'Flutter Runner';
  @override
  TaskbenchMood mood(Workspace w) => now;
  @override
  bool busy(Workspace w) => now == TaskbenchMood.working;
  @override
  Widget summary(BuildContext context, Workspace w) => const SizedBox();
  @override
  Widget body(BuildContext context, Workspace w) => const SizedBox();
}

const _clean = GitState(root: '/r', branch: 'main', sha: 'a', upstream: 'origin/main');

Finder _at(String id) => find.byKey(ValueKey('status.$id'));

void main() {
  late Workspace ws;
  late FakeGitStateSource source;
  late PanelLayout panels;
  late EditorController editor;
  late _Runner runner;
  final pressed = <String>[];

  Future<void> pump(WidgetTester tester, {double width = 488, Widget? bar}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(bottomNavigationBar: bar),
    ));
    await tester.pump();
  }

  Future<Widget> build({ProblemsController? problems, int shells = 0}) async {
    final terminals = fakeTerminals(FakePtyFactory());
    await terminals.loadShells();
    for (var i = 0; i < shells; i++) {
      terminals.add('/r');
    }
    return ListenableBuilder(
      listenable: Listenable.merge([ws, panels]),
      builder: (_, _) => StatusBar(
        workspace: ws,
        docks: [runner],
        panels: panels,
        editor: editor,
        problems: problems ?? ProblemsController(log: ws.runner.log, basesOf: () => const ['/r'], exists: (_) => true),
        terminals: terminals,
        onBranches: () => pressed.add('branches'),
        onSelectDock: pressed.add,
        onProblems: () => pressed.add('problems'),
      ),
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    pressed.clear();
    ws = await makeWorkspace();
    source = FakeGitStateSource(_clean);
    ws.attachForTest(source, selectedDir: '/r');
    panels = PanelLayout(await SharedPreferences.getInstance());
    editor = EditorController();
    runner = _Runner();
  });

  testWidgets('알릴 것이 없으면 브랜치와 최신만 보인다', (tester) async {
    await pump(tester, bar: await build());
    expect(find.text('main'), findsOneWidget);
    expect(find.text('✓ 최신'), findsOneWidget);
    for (final id in ['flutty', 'problems', 'unsaved', 'cursor', 'terminal']) {
      expect(_at(id), findsNothing, reason: id);
    }
  });

  testWidgets('충돌 중이면 다른 Git 상태 대신 그것만 보인다', (tester) async {
    await pump(tester, bar: await build());
    source.set(const GitState(root: '/r', branch: 'main', sha: 'a', upstream: 'o', ahead: 2, operation: RepoOperation.merging, conflictCount: 3));
    await tester.pumpAndSettle();
    expect(find.textContaining('3'), findsOneWidget);
    expect(find.text('↑2'), findsNothing);
  });

  testWidgets('실행기: 실행 중·실패가 보이고 누르면 그 칸으로 간다', (tester) async {
    runner.now = TaskbenchMood.working;
    await pump(tester, bar: await build());
    expect(find.text('실행 중'), findsOneWidget);
    runner.now = TaskbenchMood.failed;
    await pump(tester, width: 1000, bar: await build());
    expect(find.text('Flutter Runner: 실패'), findsOneWidget); // 넓으면 이름까지
    await tester.tap(_at('flutty'));
    expect(pressed, ['flutty']);
  });

  testWidgets('편집기: 커서 줄과 칸은 편집기가 보일 때만, 저장 안 한 파일 수는 늘 보인다', (tester) async {
    late Directory dir;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('status_bar_');
      final f = File('${dir.path}/a.dart');
      await f.writeAsString('void main() {\n  print(1);\n}\n');
      await editor.openAt(f.path, 2, 3);
    });
    addTearDown(() => dir.deleteSync(recursive: true));
    await pump(tester, width: 1000, bar: await build());
    expect(_at('cursor'), findsNothing);
    panels.show(PanelId.editor);
    await tester.pump();
    expect(find.text('줄 2, 칸 3  ·  Dart'), findsOneWidget);
    editor.activeTab!.controller.selection = const CodeLineSelection.collapsed(index: 0, offset: 4);
    await tester.pump();
    expect(find.text('줄 1, 칸 5  ·  Dart'), findsOneWidget);

    editor.activeTab!.controller.replaceSelection('x');
    await tester.pump();
    panels.close(PanelId.editor);
    await tester.pump();
    expect(find.text('저장 안 함 1'), findsOneWidget);
    await tester.tap(_at('unsaved'));
    expect(panels.isShown(PanelId.editor), isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('문제와 터미널: 좁으면 숫자만, 누르면 그 자리로 간다', (tester) async {
    final problems = ProblemsController(log: ws.runner.log, basesOf: () => const ['/r'], exists: (_) => true);
    ws.runner.log.start(['flutter', 'build'], workingDirectory: '/r')
      ..append("main.dart:2:9: Error: Undefined name 'x'.\n")
      ..exitCode = 1;
    ws.runner.log.update();
    await pump(tester, bar: await build(problems: problems, shells: 2));
    expect(find.descendant(of: _at('problems'), matching: find.text('1')), findsOneWidget);
    expect(find.descendant(of: _at('terminal'), matching: find.text('2')), findsOneWidget);
    await tester.tap(_at('problems'));
    expect(pressed, ['problems']);
    await tester.tap(_at('terminal'));
    expect(panels.isShown(PanelId.terminal), isTrue);
  });

  testWidgets('모두 나와도 최소 창과 큰 글자에서 넘치지 않는다', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    runner.now = TaskbenchMood.warning;
    final bar = await build(shells: 3);
    for (final width in [428.0, 760.0, 1240.0]) {
      for (final op in [RepoOperation.none, RepoOperation.cherryPicking]) {
        source.set(GitState(root: '/r', branch: 'feature/${'long-' * 12}', sha: 'a', upstream: 'o', ahead: 12, behind: 3, changedCount: 45, operation: op, conflictCount: 2));
        await pump(tester, width: width, bar: bar);
        expect(tester.takeException(), isNull, reason: '$width $op');
      }
    }
  });
}

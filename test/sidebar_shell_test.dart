// 사이드바와 패널 (docs/SIDEBAR_LAYOUT.md): 사이드바에서 고른 것 하나가 패널에 보이고, 나머지도 살아 있다. 가운데는 따로 켠다.

import 'dart:io';

import 'package:daylight_taskbench/docks/branch/branch_dock.dart';
import 'package:daylight_taskbench/explorer/native_files.dart';
import 'package:daylight_taskbench/docks/dock_module.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/settings/app_settings.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/theme/taskbench_style.dart';
import 'package:daylight_taskbench/explorer/explorer_panel.dart';
import 'package:daylight_taskbench/explorer/project_search_view.dart';
import 'package:daylight_taskbench/problems/problems_view.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_controller.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_store.dart';
import 'package:daylight_taskbench/remote_pc/ui/remote_pc_panel.dart';
import 'package:daylight_taskbench/ui/start_screen.dart';
import 'package:daylight_taskbench/editor/problem_marks.dart';
import 'package:daylight_taskbench/ui/shell/panels/center_area.dart';
import 'package:daylight_taskbench/settings/system_fonts.dart';
import 'package:daylight_taskbench/core/run_session.dart';
import 'package:daylight_taskbench/ui/shell/notice_panel.dart';
import 'package:daylight_taskbench/ui/shell/panel_host.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_divider.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_widths.dart';
import 'package:daylight_taskbench/ui/shell/sidebar.dart';
import 'package:daylight_taskbench/ui/shell/status_bar.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_card.dart';
import 'package:daylight_taskbench/ui/shell/taskbench_shell.dart';
import 'package:daylight_taskbench/terminal/terminal_host.dart';
import 'package:daylight_taskbench/window/window_mode.dart';
import 'package:daylight_taskbench/workspace/git_state.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:daylight_taskbench/ui/shell/shared_bar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'terminal/helpers/fake_pty.dart';
import 'terminal/helpers/fake_shell_finder.dart';
import 'test_support.dart';

/// 본문에 State 가 있는 칸 — 모드가 바뀌어도 그 State 가 유지되는지 본다.
class _ProbeDock extends DockModule {
  @override
  String get id => 'probe';
  @override
  IconData get icon => Icons.science_outlined;
  @override
  String title(AppLocalizations l10n) => 'Probe';
  @override
  Widget summary(BuildContext context, Workspace w) => const Text('요약');
  @override
  Widget body(BuildContext context, Workspace w) => const _Counter();
}

class _Counter extends StatefulWidget {
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int n = 0;
  @override
  Widget build(BuildContext context) =>
      TextButton(onPressed: () => setState(() => n++), child: Text('count $n'));
}

/// 칸이 보는 화면 크기를 글자로 보인다.
class _SizeProbeDock extends DockModule {
  @override
  String get id => 'size-probe';
  @override
  IconData get icon => Icons.straighten_rounded;
  @override
  String title(AppLocalizations l10n) => 'SizeProbe';
  @override
  Widget summary(BuildContext context, Workspace w) => const Text('요약');
  @override
  Widget body(BuildContext context, Workspace w) {
    final size = MediaQuery.sizeOf(context);
    return Text('size ${size.width}x${size.height}');
  }
}

void _openRepo(Workspace ws) => ws.attachForTest(
  FakeGitStateSource(const GitState(root: '/r', branch: 'main', sha: 'aaaaaaa1', upstream: 'origin/main')),
  selectedDir: '/r',
);

Workspace _workspaceOf(WidgetTester tester) => tester.widget<TaskbenchShell>(find.byType(TaskbenchShell)).workspace;

/// 등록한 PC 가 없고 네트워크를 읽지 않는 원격 PC.
RemotePcController _remotePc() {
  final dir = Directory.systemTemp.createTempSync('sidebar_remote');
  addTearDown(() => dir.deleteSync(recursive: true));
  final pc = RemotePcController(
    RemotePcStore(File('${dir.path}/remote_pc.json')),
    answering: (_) async => false,
    probe: (_, _) async => null,
    installed: (_) async => false,
    addresses: () async => const [],
    paired: (_) async => null,
    readThisPc: (_) async => null,
    moonlightPcs: () async => const [],
    throughVpn: (_) async => null,
  );
  addTearDown(pc.dispose);
  return pc;
}

Future<PanelLayout> _pump(
  WidgetTester tester, {
  Size size = const Size(1240, 820),
  Map<String, Object> prefs = const {},
  List<DockModule>? docks,
  bool open = true,
  RemotePcController? remotePc,
  WindowModeController? window,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final settings = await AppSettings.load();
  final panels = PanelLayout(await SharedPreferences.getInstance());
  final ws = await makeWorkspace(); // 저장값을 비운다
  if (prefs['dock_expanded'] case final String id) await ws.prefs.setString('dock_expanded', id);
  if (open) _openRepo(ws);
  await tester.pumpWidget(
    PanelLayoutScope(
      panels: panels,
      child: AppSettingsScope(
        settings: settings,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TaskbenchShell(
            workspace: ws,
            docks: docks ?? [_ProbeDock()],
            onAbout: () {},
            panels: panels,
            remotePc: remotePc,
            windowMode: window,
            terminals: fakeTerminals(FakePtyFactory()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return panels;
}

/// 사이드바의 메뉴 단추.
Finder _item(String id) => find.byKey(ValueKey('sidebar.$id'));

bool _selected(WidgetTester tester, String id) =>
    tester.widget<IconButton>(find.descendant(of: _item(id), matching: find.byType(IconButton))).isSelected!;

/// 실행기 칸 — [runnerId]마다 본문이 다르다.
class _RunnerDock extends _ProbeDock {
  _RunnerDock(this.runnerId);
  final String runnerId;
  TaskbenchMood now = TaskbenchMood.idle;
  int stops = 0;
  @override
  void stop(Workspace w) => stops++;
  void show(TaskbenchMood m) {
    now = m;
    notifyListeners();
  }

  @override
  TaskbenchMood mood(Workspace w) => now;
  @override
  bool busy(Workspace w) => now == TaskbenchMood.working;
  @override
  String get id => runnerId;
  @override
  bool get isRunner => true;
  @override
  String title(AppLocalizations l10n) => '$runnerId Runner';
  @override
  Widget body(BuildContext context, Workspace w) => Text('body $runnerId');
}

/// 창 대신 바뀐 모드만 적는다.
class _FakeWindow extends WindowModeController {
  _FakeWindow(super.prefs);
  final modes = <WindowMode>[];

  /// 왼쪽을 고정했는지.
  final fixedLeft = <bool>[];
  @override
  Future<void> switchTo(WindowMode mode, {bool fixLeft = false}) async {
    modes.add(mode);
    fixedLeft.add(fixLeft);
  }
}

/// 글자를 치는 칸 — 숨은 패널이 키보드를 쥐고 있지 않은지 본다.
class _FieldDock extends _ProbeDock {
  @override
  String get id => 'field';
  @override
  String title(AppLocalizations l10n) => 'Field';
  @override
  Widget body(BuildContext context, Workspace w) => const TextField();
  @override
  bool get isRunner => true;
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  final primary = defaultTargetPlatform == TargetPlatform.macOS ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft;
  await tester.sendKeyDownEvent(primary);
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyUpEvent(primary);
  await tester.pump();
}

void main() {
  for (final size in const [Size(488, 960), Size(428, 560), Size(1240, 820)]) {
    testWidgets('사이드바 윗변은 패널 윗변과 같고, 왼쪽 가장자리에 붙어 아이콘 수만큼만 내려온다 (${size.width})', (tester) async {
      final panels = await _pump(tester, size: size, docks: [BranchDock()]);
      if (size.width > 1000) {
        panels.show(PanelId.editor);
        await tester.pumpAndSettle();
      }
      final bar = tester.getRect(find.byType(Sidebar));
      final cards = find.byType(PanelCard);
      expect(cards, findsNWidgets(size.width > 1000 ? 2 : 1));
      for (var i = 0; i < cards.evaluate().length; i++) {
        expect(tester.getRect(cards.at(i)).top, bar.top);
        expect(tester.getRect(cards.at(i)).bottom, size.height - statusBarHeight - PanelWidths.pad);
      }
      expect(bar.left, 0);
      expect(bar.width, PanelWidths.sidebar);
      expect(bar.height, lessThan(420));
      expect(tester.getRect(cards.last).right, size.width - PanelWidths.pad);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('메뉴 순서: 만들기, Git, Runner, 탐색기, 에디터, 터미널, 원격, 알림', (tester) async {
    await _pump(tester, docks: [BranchDock()]);
    final y = [for (final id in ['make', 'branch', 'runner', 'explorer', 'editor', 'terminal', 'remote', 'notices']) tester.getRect(_item(id)).top];
    expect(y, [...y]..sort());
    expect(y.toSet(), hasLength(8));
  });

  testWidgets('모든 메뉴는 누르면 보이고 다시 누르면 꺼진다. 다른 패널과 칸의 State 는 그대로다', (tester) async {
    final panels = await _pump(tester, remotePc: _remotePc());
    await tester.tap(find.text('count 0'));
    await tester.pump();
    for (final id in ['runner', 'explorer', 'editor', 'terminal', 'remote', 'notices']) {
      expect(_selected(tester, id), isFalse, reason: id);
      await tester.tap(_item(id));
      await tester.pumpAndSettle();
      expect(_selected(tester, id), isTrue, reason: id);
      expect(panels.isOpen(PanelId.git), isTrue, reason: id);
      await tester.tap(_item(id));
      await tester.pumpAndSettle();
      expect([_selected(tester, id), _selected(tester, 'probe')], [false, true], reason: id);
      expect(find.text('count 1'), findsOneWidget, reason: id);
    }
    // Git 도 끌 수 있고, 모두 끄면 안내가 나온다.
    await tester.tap(_item('probe'));
    await tester.pumpAndSettle();
    expect(find.byType(PanelCard), findsNothing);
    expect(find.text('사이드바에서 볼 패널을 고르세요'), findsOneWidget);
    await tester.tap(_item('probe'));
    await tester.pumpAndSettle();
    expect(find.text('count 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('같은 쪽에 둘 이상 켜면 탭이 나오고, 탭으로 바꾸고 x 로 닫는다', (tester) async {
    final panels = await _pump(tester, size: const Size(428, 560), remotePc: _remotePc());
    Finder tab(String id) => find.byKey(ValueKey('panelTab.$id'));
    expect(tab('git'), findsNothing); // 하나면 탭이 없다
    for (final id in ['runner', 'remote', 'notices']) {
      await tester.tap(_item(id));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull); // 최소 창에서 네 개
    final x = [for (final id in ['git', 'runner', 'remote', 'notices']) tester.getRect(tab(id)).left];
    expect(x, [...x]..sort());
    await tester.tap(tab('git'));
    await tester.pumpAndSettle();
    expect(find.text('count 0'), findsOneWidget);
    // 가려진 메뉴를 누르면 꺼지지 않고 앞으로 나온다.
    await tester.tap(_item('remote'));
    await tester.pumpAndSettle();
    expect(panels.isShown(PanelId.remote), isTrue);
    await tester.tap(find.byTooltip('패널 닫기'));
    await tester.pumpAndSettle();
    expect([panels.isOpen(PanelId.remote), panels.isShown(PanelId.git)], [false, true]); // 직전에 보던 것
  });

  testWidgets('닫기 단추는 모든 패널에 하나씩 있고 그 패널만 끈다', (tester) async {
    final panels = await _pump(tester, remotePc: _remotePc());
    for (final id in PanelId.values) {
      for (final other in PanelId.values) {
        panels.close(other);
      }
      panels.show(id);
      await tester.pumpAndSettle();
      expect(find.byTooltip('패널 닫기'), findsOneWidget, reason: '$id');
      await tester.tap(find.byTooltip('패널 닫기'));
      await tester.pumpAndSettle();
      expect(panels.isOpen(id), isFalse, reason: '$id');
    }
  });

  testWidgets('지난번에 본 실행기가 있는 저장소를 열면 그 실행기부터, 없으면 Git 부터 보인다', (tester) async {
    await _pump(tester, docks: [_ProbeDock(), _RunnerDock('A'), _RunnerDock('B')], prefs: {'dock_expanded': 'B'});
    expect(find.text('body B'), findsOneWidget);
    expect([_selected(tester, 'probe'), _selected(tester, 'runner')], [false, true]);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, docks: [_ProbeDock(), _RunnerDock('A')], prefs: {'dock_expanded': 'B'});
    expect(find.text('count 0'), findsOneWidget);
  });

  testWidgets('에디터와 터미널은 가운데 한 자리에서 탭으로 바뀌고, 아이콘은 따로다. 칸의 State 는 남는다', (tester) async {
    final panels = await _pump(tester);
    await tester.tap(find.text('count 0'));
    await tester.pump();
    Finder tab(String id) => find.byKey(ValueKey('panelTab.$id'));
    await tester.tap(_item('terminal'));
    await tester.pumpAndSettle();
    final terminal = tester.getRect(find.byType(TerminalHost));
    expect(tester.getRect(find.text('count 1')).left, greaterThan(terminal.right));
    expect(tab('terminal'), findsNothing); // 하나면 탭이 없다
    await tester.tap(_item('editor'));
    await tester.pumpAndSettle();
    expect([tab('editor').evaluate().length, tab('terminal').evaluate().length, tab('git').evaluate().length], [1, 1, 0]);
    expect(find.byType(TerminalHost), findsNothing); // 방금 켠 쪽이 앞이다
    expect(tester.getRect(find.byType(CenterArea)).left, terminal.left);
    await tester.tap(tab('terminal'));
    await tester.pumpAndSettle();
    expect([_selected(tester, 'terminal'), _selected(tester, 'editor'), panels.isOpen(PanelId.editor)], [true, false, true]);
    // 하나를 끄면 다른 쪽이 남고, 둘 다 끄면 가운데가 사라진다.
    await tester.tap(_item('terminal'));
    await tester.pumpAndSettle();
    expect(find.byType(CenterArea), findsOneWidget);
    await tester.tap(_item('editor'));
    await tester.pumpAndSettle();
    expect(find.byType(PanelCard), findsOneWidget);
    expect(find.text('count 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('실행기가 둘이면 아이콘은 하나고 머리줄 아래에서 고른다. 다른 메뉴에 다녀와도 고른 실행기다', (tester) async {
    await _pump(tester, docks: [_ProbeDock(), _RunnerDock('A'), _RunnerDock('B')]);
    await tester.tap(_item('runner'));
    await tester.pumpAndSettle();
    expect(find.text('body A'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'B Runner'));
    await tester.pumpAndSettle();
    expect(find.text('body B'), findsOneWidget);
    expect(find.text('body A'), findsNothing);
    await tester.tap(_item('probe'));
    await tester.pumpAndSettle();
    await tester.tap(_item('runner'));
    await tester.pumpAndSettle();
    expect(find.text('body B'), findsOneWidget);
  });

  testWidgets('느낌표: 충돌은 Git, 실패는 Runner 아이콘에만. 변경·실행 중에는 없다', (tester) async {
    final b = _RunnerDock('B');
    await _pump(tester, docks: [BranchDock(), _RunnerDock('A'), b]);
    final ws = (tester.state(find.byType(TaskbenchShell)).widget as TaskbenchShell).workspace;
    bool marked(String id) => find.descendant(of: _item(id), matching: find.byIcon(Icons.priority_high_rounded)).evaluate().isNotEmpty;
    String tip(String id) => tester.widget<IconButton>(find.descendant(of: _item(id), matching: find.byType(IconButton))).tooltip!;
    Future<void> git(GitState g) async {
      ws.attachForTest(FakeGitStateSource(g), selectedDir: '/r');
      await tester.pump();
      await tester.pump();
    }

    await git(const GitState(root: '/r', branch: 'main', sha: 'a', upstream: 'o', ahead: 2, changedCount: 3));
    b.show(TaskbenchMood.working);
    await tester.pump();
    expect([marked('branch'), marked('runner')], [false, false]);

    await git(const GitState(root: '/r', branch: 'main', sha: 'a', operation: RepoOperation.merging, conflictCount: 2));
    expect([marked('branch'), marked('runner')], [true, false]);
    expect(tip('branch'), contains('2'));
    await git(const GitState(root: '/r', branch: 'main', sha: 'a', operation: RepoOperation.merging));
    expect(marked('branch'), isFalse); // 충돌을 다 풀었다

    b.show(TaskbenchMood.failed);
    await tester.pump();
    expect([marked('branch'), marked('runner')], [false, true]);
    expect(tip('runner'), contains('B Runner: 실패'));
    b.show(TaskbenchMood.working); // 다시 실행
    await tester.pump();
    expect(marked('runner'), isFalse);
  });

  testWidgets('실행기가 하나면 고르는 줄이 없다', (tester) async {
    await _pump(tester, docks: [_ProbeDock(), _RunnerDock('A')]);
    await tester.tap(_item('runner'));
    await tester.pumpAndSettle();
    expect(find.text('body A'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('탐색기 단축키: 탐색기를 옆에 보이고, 다시 누르면 끈다', (tester) async {
    final panels = await _pump(tester);
    await _press(tester, LogicalKeyboardKey.keyE);
    await tester.pumpAndSettle();
    expect(panels.isShown(PanelId.explorer), isTrue);
    await _press(tester, LogicalKeyboardKey.keyE);
    await tester.pumpAndSettle();
    expect(panels.isOpen(PanelId.explorer), isFalse);
    expect(find.text('count 0'), findsOneWidget);
  });

  testWidgets('글자를 치던 패널을 숨기면 그 패널은 키보드를 놓고, 셸 단축키가 계속 듣는다', (tester) async {
    final panels = await _pump(tester, docks: [_ProbeDock(), _FieldDock()]);
    await tester.tap(_item('runner'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pump();
    final field = FocusManager.instance.primaryFocus;
    await tester.tap(_item('probe'));
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus, isNot(field));
    await _press(tester, LogicalKeyboardKey.keyE);
    await tester.pumpAndSettle();
    expect(panels.isShown(PanelId.explorer), isTrue);
  });

  testWidgets('숨은 탐색기는 살아 있어도 끌어놓은 폴더를 가로채지 않는다', (tester) async {
    final panels = await _pump(tester);
    panels.show(PanelId.explorer);
    await tester.pumpAndSettle();
    final center = tester.getCenter(find.byType(ExplorerPanel));
    expect(ExplorerDropZone.contains(center), isTrue);
    panels.close(PanelId.explorer);
    await tester.pumpAndSettle();
    expect(ExplorerDropZone.contains(center), isFalse);
  });

  testWidgets('알림: 실행 결과가 쌓이고 안 읽은 수가 보이며, 열면 사라진다. 다른 메뉴로 돌아올 수 있다', (tester) async {
    final a = _RunnerDock('A');
    final panels = await _pump(tester, size: const Size(488, 960), docks: [_ProbeDock(), a]);
    final ws = (tester.state(find.byType(TaskbenchShell)).widget as TaskbenchShell).workspace;
    Finder badge() => find.descendant(of: _item('notices'), matching: find.byType(Badge));
    expect(badge(), findsNothing);
    a.onRunEnded!(const RunEnd(ok: false, what: 'flutter build macos', output: 'boom', folder: '/w/my_app'));
    a.onRunEnded!(const RunEnd(ok: true, what: 'flutter build macos', folder: '/w/my_app'));
    await tester.pump();
    expect(find.descendant(of: badge(), matching: find.text('2')), findsOneWidget);
    expect(ws.notices.items.last.text, 'A Runner: 실패 · flutter build macos');
    expect(ws.notices.items.last.project, 'my_app');

    await tester.tap(_item('notices'));
    await tester.pumpAndSettle();
    expect(panels.isShown(PanelId.notices), isTrue);
    expect([_selected(tester, 'probe'), _selected(tester, 'notices')], [false, true]);
    expect(find.byType(NoticePanel), findsOneWidget);
    expect(badge(), findsNothing);
    expect(find.text('count 0'), findsNothing);

    await tester.tap(_item('probe'));
    await tester.pumpAndSettle();
    expect(find.byType(NoticePanel), findsNothing);
    expect(find.text('count 0'), findsOneWidget);
    expect(ws.notices.items, hasLength(2)); // 읽어도 지워지지 않는다
  });

  testWidgets('원격 연결은 패널로 보이고, 다른 메뉴에 다녀와도 하던 단계가 남는다', (tester) async {
    final panels = await _pump(tester, size: const Size(428, 560), remotePc: _remotePc());
    expect(find.byType(RemotePcPanel), findsNothing); // 열기 전에는 만들지 않는다
    await tester.tap(_item('remote'));
    await tester.pumpAndSettle();
    expect(panels.isShown(PanelId.remote), isTrue);
    expect([_selected(tester, 'probe'), _selected(tester, 'remote')], [false, true]);
    await tester.tap(find.text('접속하는 PC'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 점검'), findsOneWidget);
    await tester.tap(find.text('2 연결'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(_item('probe'));
    await tester.pumpAndSettle();
    expect(find.text('count 0'), findsOneWidget);
    expect(find.byType(RemotePcPanel), findsNothing);
    await tester.tap(_item('remote'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '2 연결')).selected, isTrue);
  });

  group('메인 화면', () {
    testWidgets('사이드바 없이 시작하고, GitHub 관리 옆의 단추로 원격 연결을 열었다가 닫는다', (tester) async {
      final panels = await _pump(tester, size: const Size(428, 560), docks: [BranchDock()], open: false, remotePc: _remotePc());
      expect(find.byType(Sidebar), findsNothing);
      expect(find.byType(StatusBar), findsNothing);
      expect(find.byTooltip('메인 화면으로'), findsNothing);
      final admin = tester.getRect(find.text('GitHub 관리'));
      final remote = tester.getRect(find.text('원격 연결'));
      expect(remote.top, admin.top); // 한 줄
      expect(remote.left, greaterThan(admin.right));

      await tester.tap(find.text('원격 연결'));
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsNothing);
      expect(find.byType(Sidebar), findsNothing);
      // 사이드바가 없으니 패널이 창 폭을 다 쓴다.
      final card = tester.getRect(find.byType(PanelCard));
      expect([card.left, card.right], [PanelWidths.pad, 428 - PanelWidths.pad]);
      await tester.tap(find.byTooltip('패널 닫기'));
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsOneWidget);
      expect(panels.isOpen(PanelId.remote), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('원격 연결을 보다가 저장소를 열면 그 저장소가 보인다', (tester) async {
      await _pump(tester, size: const Size(488, 960), open: false, remotePc: _remotePc());
      await tester.tap(find.text('원격 연결'));
      await tester.pumpAndSettle();
      _openRepo(_workspaceOf(tester));
      await tester.pumpAndSettle();
      expect(find.text('count 0'), findsOneWidget);
      expect(_selected(tester, 'probe'), isTrue);
    });
  });

  group('홈 단추', () {
    for (final size in const [Size(1240, 820), Size(488, 860)]) {
      testWidgets('고치던 파일을 둔 채 돌아갔다가 다른 저장소를 열어도 편집기와 단추가 동작한다 (${size.width.toInt()})', (tester) async {
        final dir = (await tester.runAsync(() => tempDir('homeedit')))!;
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/pubspec.yaml')..writeAsStringSync('name: a\nversion: 1.0.0\n');
        final panels = await _pump(tester);
        final ws = _workspaceOf(tester);
        Future<void> settle() async {
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
        }

        await tester.tap(_item('editor'));
        await settle();
        final editor = tester.widget<CenterArea>(find.byType(CenterArea)).editor;
        await tester.runAsync(() => editor.openFile(file.path));
        await settle();
        editor.activeTab!.controller.text = 'name: b\nversion: 1.0.0\n';
        editor.activeTab!.focusNode.requestFocus();
        await settle();
        expect(editor.activeTab!.dirty, isTrue);
        await tester.tap(find.byTooltip('메인 화면으로'));
        await settle();
        tester.view.physicalSize = size;
        await settle();
        ws.attachForTest(FakeGitStateSource(const GitState(root: '/other', branch: 'main', sha: 'b')), selectedDir: '/other');
        await settle();
        tester.view.physicalSize = const Size(1240, 820);
        await settle();
        expect(tester.takeException(), isNull);
        expect(editor.activeTab!.dirty, isTrue);
        await tester.tap(_item('notices'));
        await settle();
        expect(panels.isShown(PanelId.notices), isTrue);
      });
    }

    testWidgets('메인 화면에 다녀오면 켜 둔 패널이 그대로고, 원격 연결이나 알림만 보던 중이었으면 칸이 보인다', (tester) async {
      final panels = await _pump(tester, size: const Size(428, 560), remotePc: _remotePc());
      final ws = _workspaceOf(tester);
      final home = find.byTooltip('메인 화면으로');
      expect(tester.getRect(home).right, lessThanOrEqualTo(tester.getRect(find.byTooltip('새로 고침').first).left));
      for (final (id, expected) in [
        (PanelId.git, PanelId.git),
        (PanelId.remote, PanelId.git),
        (PanelId.notices, PanelId.git),
      ]) {
        panels.show(id);
        await tester.pumpAndSettle();
        await tester.tap(home);
        await tester.pumpAndSettle();
        expect(ws.isOpen, isFalse, reason: '$id');
        expect(find.byType(StartScreen), findsOneWidget, reason: '$id');
        _openRepo(ws);
        await tester.pumpAndSettle();
        expect(panels.front(PanelSide.right), expected, reason: '$id');
        expect(panels.isOpen(id), isTrue, reason: '$id');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('실행 중이면 묻고, 그러라고 해야 중지하고 돌아간다', (tester) async {
      final a = _RunnerDock('A');
      await _pump(tester, size: const Size(488, 960), docks: [_ProbeDock(), a]);
      final ws = _workspaceOf(tester);
      // 실행 중에는 점이 계속 깜빡여 pumpAndSettle 이 끝나지 않는다.
      Future<void> settle() async {
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      a.show(TaskbenchMood.working);
      await tester.tap(find.byTooltip('메인 화면으로'));
      await settle();
      await tester.tap(find.text('취소'));
      await settle();
      expect([ws.isOpen, a.stops], [true, 0]);
      await tester.tap(find.byTooltip('메인 화면으로'));
      await settle();
      await tester.tap(find.text('중지하고 돌아가기'));
      await settle();
      expect([ws.isOpen, a.stops], [false, 1]);
    });

    testWidgets('편집기를 켠 채 돌아가면 좁은 창이 되고, 다시 열면 넓어진다', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final window = _FakeWindow(await SharedPreferences.getInstance());
      final panels = await _pump(tester, window: window);
      await tester.tap(_item('editor'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('메인 화면으로'));
      await tester.pumpAndSettle();
      expect(find.byType(CenterArea), findsNothing);
      expect(panels.isShown(PanelId.editor), isTrue);
      _openRepo(_workspaceOf(tester));
      await tester.pumpAndSettle();
      expect(find.byType(CenterArea), findsOneWidget);
      expect(window.modes, [WindowMode.expanded, WindowMode.dock, WindowMode.expanded]);
    });
  });

  for (final side in ['left', 'right']) {
    for (final editor in [true, false]) {
      testWidgets('탐색기는 왼쪽, 나머지는 오른쪽이고 한쪽을 바꿔도 다른 쪽은 제자리다 (사이드바 $side, 편집기 $editor)', (tester) async {
        final size = editor ? const Size(1240, 820) : const Size(756, 820);
        await _pump(tester, size: size, prefs: {'sidebar_side': side}, docks: [_ProbeDock(), _RunnerDock('A')], remotePc: _remotePc());
        Rect rect(Type t) => tester.getRect(find.byType(t));
        await tester.tap(find.text('count 0'));
        await tester.tap(_item('explorer'));
        if (editor) await tester.tap(_item('editor'));
        await tester.pumpAndSettle();
        expect(find.text('count 1'), findsOneWidget);
        final left = rect(ExplorerPanel);
        Rect right() => tester.getRect(find.byType(PanelHost).last);
        final place = right();
        expect(left.right, lessThan(place.left));
        expect(place.width, greaterThanOrEqualTo(PanelColumn.right.minCard));
        expect(place.right, size.width - PanelWidths.pad - (side == 'right' ? PanelWidths.sidebar : 0));
        for (final id in ['runner', 'remote', 'notices', 'probe']) {
          await tester.tap(_item(id));
          await tester.pumpAndSettle();
          expect([_selected(tester, id), _selected(tester, 'explorer')], [true, true], reason: id);
          expect([right(), rect(ExplorerPanel)], [place, left], reason: id);
        }
        await tester.tap(_item('explorer'));
        await tester.pumpAndSettle();
        expect(find.byType(ExplorerPanel), findsNothing);
        expect(right().right, place.right);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('편집기만, 편집기와 탐색기만 켜도 남는 폭을 다 쓴다', (tester) async {
    final panels = await _pump(tester);
    panels
      ..show(PanelId.editor)
      ..close(PanelId.git);
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byType(PanelCard));
    expect([card.left, card.right], [PanelWidths.sidebar + PanelWidths.pad, 1240 - PanelWidths.pad]);
    expect(find.byType(PanelDivider), findsNothing);
    panels.show(PanelId.explorer);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(PanelCard).last).right, 1240 - PanelWidths.pad);
    expect(find.byType(PanelDivider), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('창은 켠 자리 수를 따른다: 탭은 그대로, 양쪽이면 중간, 편집기면 넓은 창', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final window = _FakeWindow(await SharedPreferences.getInstance());
    await _pump(tester, window: window);
    for (final id in ['runner', 'explorer', 'editor', 'editor', 'explorer']) {
      await tester.tap(_item(id));
      await tester.pumpAndSettle();
    }
    expect(window.modes, [WindowMode.pair, WindowMode.expanded, WindowMode.pair, WindowMode.dock]);
    expect(window.fixedLeft, everyElement(isFalse)); // 오른쪽 패널이 늘 남는다
  });

  testWidgets('왼쪽 패널만 보던 중이면 창이 오른쪽으로 넓어지고, 메인 화면을 오가도 같은 쪽이다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final window = _FakeWindow(await SharedPreferences.getInstance());
    await _pump(tester, window: window);
    for (final id in ['explorer', 'probe', 'editor']) {
      await tester.tap(_item(id));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('메인 화면으로'));
    await tester.pumpAndSettle();
    _openRepo(_workspaceOf(tester));
    await tester.pumpAndSettle();
    await tester.tap(_item('probe'));
    await tester.pumpAndSettle();
    await tester.tap(_item('editor'));
    await tester.pumpAndSettle();
    expect(window.modes, [WindowMode.pair, WindowMode.dock, WindowMode.expanded, WindowMode.dock, WindowMode.expanded, WindowMode.pair]);
    expect(window.fixedLeft, [false, true, true, true, true, false]);
  });

  testWidgets('사이드바를 옮겨도 탐색기·가운데·패널의 순서와 폭이 그대로다', (tester) async {
    final panels = await _pump(tester);
    panels
      ..show(PanelId.editor)
      ..show(PanelId.explorer);
    await tester.pumpAndSettle();
    List<Rect> rects() => [tester.getRect(find.byType(PanelHost).last), for (final t in [CenterArea, ExplorerPanel]) tester.getRect(find.byType(t))];
    final before = rects();
    await tester.tap(_item('side'));
    await tester.pumpAndSettle();
    expect(rects(), [for (final r in before) r.shift(const Offset(-PanelWidths.sidebar, 0))]);
  });

  testWidgets('창이 아직 좁아도 탐색기와 Git 이 넘치지 않고, 창이 바뀌어도 State 가 남는다', (tester) async {
    final panels = await _pump(tester, size: const Size(488, 860));
    await tester.tap(find.text('count 0'));
    await tester.tap(_item('explorer'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final explorer = tester.state(find.byType(ExplorerPanel));
    for (final width in [640.0, 1240.0, 488.0]) {
      tester.view.physicalSize = Size(width, 860);
      width > 1000 ? panels.show(PanelId.editor) : panels.close(PanelId.editor);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$width');
      expect(find.text('count 1'), findsOneWidget);
      expect(identical(tester.state(find.byType(ExplorerPanel)), explorer), isTrue);
    }
  });

  group('사이드바 위치', () {
    for (final size in const [Size(488, 960), Size(428, 560), Size(1240, 820)]) {
      testWidgets('오른쪽으로 옮겨도 가운데 · 패널 순서는 그대로다 (${size.width})', (tester) async {
        final panels = await _pump(tester, size: size, docks: [BranchDock()], prefs: {'sidebar_side': 'right'});
        if (size.width > 1000) {
          panels.show(PanelId.editor);
          await tester.pumpAndSettle();
        }
        final bar = tester.getRect(find.byType(Sidebar));
        final rects = [for (final e in find.byType(PanelCard).evaluate()) tester.getRect(find.byWidget(e.widget))]
          ..sort((a, b) => a.left.compareTo(b.left));
        expect(bar.right, size.width);
        expect(rects.first.left, PanelWidths.pad);
        expect(rects.last.right, bar.left - PanelWidths.pad);
        for (final r in rects) {
          expect([r.top, r.bottom], [bar.top, size.height - statusBarHeight - PanelWidths.pad]);
        }
        if (size.width > 1000) {
          expect(tester.getRect(find.byType(CenterArea)).right, lessThan(rects.last.left));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('⇄ 단추로 옮기고, 칸과 가운데의 State 가 남는다', (tester) async {
      final panels = await _pump(tester);
      await tester.tap(find.text('count 0'));
      panels.show(PanelId.editor);
      await tester.pumpAndSettle();
      final center = tester.state(find.descendant(of: find.byType(CenterArea), matching: find.byWidgetPredicate((w) => w is StatefulWidget)).first);
      await tester.tap(_item('side'));
      await tester.pumpAndSettle();
      expect(panels.sidebarSide, SidebarSide.right);
      expect(tester.getRect(find.byType(Sidebar)).right, 1240);
      expect(find.text('count 1'), findsOneWidget);
      expect(center.mounted, isTrue);
      await tester.tap(_item('side'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(Sidebar)).left, 0);
      expect(find.text('count 1'), findsOneWidget);
    });

    testWidgets('끌기: 반대쪽 반으로 넘겨 놓으면 옮겨지고, 넘기지 않으면 그대로다. 끄는 동안 놓일 쪽을 보인다', (tester) async {
      final panels = await _pump(tester, size: const Size(488, 960));
      final g = await tester.startGesture(tester.getCenter(_item('explorer')), kind: PointerDeviceKind.mouse);
      await g.moveBy(const Offset(30, 0));
      await g.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(tester.getRect(find.byType(SidebarGhost)).left, 0);
      await g.moveBy(const Offset(300, 0));
      await tester.pump();
      expect(tester.getRect(find.byType(SidebarGhost)).right, 488);
      expect(tester.getRect(find.byType(SidebarGhost)).height, tester.getRect(find.byType(Sidebar)).height);
      await g.moveBy(const Offset(-300, 0));
      await g.up();
      await tester.pumpAndSettle();
      expect(panels.sidebarSide, SidebarSide.left);
      expect(find.byType(SidebarGhost), findsNothing);
      expect(panels.isShown(PanelId.explorer), isFalse); // 끌기는 누르기가 아니다

      await tester.dragFrom(tester.getCenter(_item('explorer')), const Offset(400, 0), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(panels.sidebarSide, SidebarSide.right);
      await tester.dragFrom(tester.getCenter(_item('explorer')), const Offset(-400, 0), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(panels.sidebarSide, SidebarSide.left);
    });

    testWidgets('마우스가 조금 흔들려도 누른 것으로 본다', (tester) async {
      final panels = await _pump(tester, size: const Size(488, 960));
      final g = await tester.startGesture(tester.getCenter(_item('explorer')), kind: PointerDeviceKind.mouse);
      await g.moveBy(const Offset(4, 1));
      await g.moveBy(const Offset(4, 1));
      await g.up();
      await tester.pumpAndSettle();
      expect(panels.isShown(PanelId.explorer), isTrue);
      expect(panels.sidebarSide, SidebarSide.left);
    });

    testWidgets('사이드바가 오른쪽이어도 구분선을 왼쪽으로 끌면 패널이 넓어진다', (tester) async {
      final panels = await _pump(tester, prefs: {'sidebar_side': 'right'});
      panels.show(PanelId.editor);
      await tester.pumpAndSettle();
      double width() => tester.getRect(find.byType(PanelHost).last).width;
      final before = width();
      await tester.drag(find.byType(PanelDivider), const Offset(-60, 0), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(width(), greaterThan(before + 20));
    });

    testWidgets('설정에서도 바꾼다', (tester) async {
      SystemFonts.instance.debugSet(['Segoe UI', 'Consolas']);
      final panels = await _pump(tester, size: const Size(900, 900));
      await tester.tap(find.byTooltip('설정').first);
      await tester.pumpAndSettle();
      final button = find.descendant(of: find.byType(SegmentedButton<SidebarSide>), matching: find.text('오른쪽'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(panels.sidebarSide, SidebarSide.right);
      expect(tester.takeException(), isNull);
    });
  });

  group('패널 옮기기', () {
    Future<PanelLayout> two(WidgetTester tester, {Size size = const Size(1440, 820), Map<String, Object> prefs = const {}}) async {
      final panels = await _pump(tester, size: size, prefs: prefs, docks: [_ProbeDock(), _RunnerDock('A')], remotePc: _remotePc());
      await tester.tap(find.text('count 0'));
      await tester.tap(_item('runner'));
      await tester.pumpAndSettle();
      await tester.tap(_item('probe'));
      await tester.pumpAndSettle();
      return panels;
    }

    testWidgets('화살표로 Git 을 왼쪽에 두면 Runner 와 나란히 보이고 State 가 남는다. 다시 누르면 돌아온다', (tester) async {
      final panels = await two(tester);
      expect(find.byType(PanelDivider), findsNothing);
      await tester.tap(find.byTooltip('이 패널을 왼쪽으로 옮기기'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect([find.text('count 1').evaluate().length, find.text('body A').evaluate().length], [1, 1]);
      expect(tester.getRect(find.text('count 1')).right, lessThan(tester.getRect(find.text('body A')).left));
      expect(panels.windowMode, WindowMode.pairWide);
      // 가운데를 켜면 그 사이에 들어간다.
      await tester.tap(_item('editor'));
      await tester.pumpAndSettle();
      final center = tester.getRect(find.byType(CenterArea));
      expect(tester.getRect(find.text('count 1')).right, lessThan(center.left));
      expect(tester.getRect(find.text('body A')).left, greaterThan(center.right));
      expect(panels.windowMode, WindowMode.expandedWide);
      await tester.tap(find.byTooltip('이 패널을 오른쪽으로 옮기기'));
      await tester.pumpAndSettle();
      expect(find.text('count 1'), findsOneWidget);
      expect(find.text('body A'), findsNothing); // 다시 탭 뒤다
      expect(panels.isDefaultPlaces, isTrue);
      expect(tester.takeException(), isNull);
    });

    for (final from in ['머리줄', '탭']) {
      testWidgets('$from을 반대쪽 반에 끌어 놓으면 옮겨지고, 끄는 동안 놓일 자리가 보인다', (tester) async {
        final panels = await two(tester);
        final grip = from == '탭' ? find.byKey(const ValueKey('panelTab.git')) : find.descendant(of: find.byType(PanelHost), matching: find.text('Probe'));
        final start = tester.getCenter(grip);
        var g = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
        await g.moveBy(const Offset(30, 0));
        await g.moveBy(const Offset(30, 0));
        await tester.pump();
        expect(find.byType(PanelGhost), findsOneWidget);
        await g.up(); // 넘기지 않았는데 창 왼쪽 반에서 시작했을 수 있다
        await tester.pumpAndSettle();
        expect(find.byType(PanelGhost), findsNothing);
        panels.move(PanelId.git, PanelSide.right);
        await tester.pumpAndSettle();
        g = await tester.startGesture(tester.getCenter(grip), kind: PointerDeviceKind.mouse);
        await g.moveTo(const Offset(700, 400));
        await g.moveTo(const Offset(200, 400));
        await tester.pump();
        final ghost = tester.getRect(find.byType(PanelGhost));
        expect(ghost.left, PanelWidths.sidebar + PanelWidths.pad);
        expect(panels.sideOf(PanelId.git), PanelSide.right); // 아직 놓지 않았다
        await g.up();
        await tester.pumpAndSettle();
        expect(panels.sideOf(PanelId.git), PanelSide.left);
        expect(find.byType(PanelGhost), findsNothing);
        expect(find.text('count 1'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('하나만 켰거나 편집기와 터미널이면 옮기는 단추가 없다. 탐색기 최소 폭에도 단추가 모두 들어간다', (tester) async {
      final panels = await _pump(tester);
      final arrows = find.byWidgetPredicate((w) => w is Tooltip && (w.message ?? '').startsWith('이 패널을'));
      expect(arrows, findsNothing);
      panels
        ..show(PanelId.terminal)
        ..show(PanelId.editor)
        ..close(PanelId.git);
      await tester.pumpAndSettle();
      expect(arrows, findsNothing);
      panels
        ..show(PanelId.git)
        ..show(PanelId.explorer);
      tester.view.physicalSize = Size(expandedSpec.minimum.width, 820);
      await tester.pumpAndSettle();
      expect(arrows, findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    for (final (mode, size) in [(WindowMode.pairWide, pairWideSpec.minimum), (WindowMode.expandedWide, expandedWideSpec.minimum)]) {
      testWidgets('양쪽이 넓은 패널이어도 최소 창에서 최소 폭을 지킨다 (${mode.name})', (tester) async {
        final panels = await _pump(tester, size: size, docks: [BranchDock(), _RunnerDock('A')], prefs: {'panel_left': ['git', 'explorer']});
        panels.show(PanelId.runner);
        if (mode == WindowMode.expandedWide) panels.show(PanelId.editor);
        await tester.pumpAndSettle();
        expect(panels.windowMode, mode);
        final cards = find.byType(PanelCard);
        for (final i in [0, cards.evaluate().length - 1]) {
          expect(tester.getSize(cards.at(i)).width, greaterThanOrEqualTo(PanelColumn.right.minCard));
        }
        expect(tester.takeException(), isNull);
        // 창이 아직 좁아도(넓어지는 중) 넘치지 않는다.
        tester.view.physicalSize = const Size(428, 560);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('탐색기를 오른쪽에 두면 Git 이 남는 폭을 쓰고, 구분선은 탐색기 폭을 바꾼다', (tester) async {
      await _pump(tester, size: const Size(900, 820), prefs: {'panel_left': ['git']});
      await tester.tap(_item('explorer'));
      await tester.pumpAndSettle();
      double width() => tester.getRect(find.byType(PanelHost).last).width;
      expect(width(), PanelColumn.explorer.normal - PanelColumn.explorer.gap);
      await tester.drag(find.byType(PanelDivider), const Offset(-60, 0), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(width(), greaterThan(PanelColumn.explorer.normal + 20));
      expect(tester.takeException(), isNull);
    });

    testWidgets('설정의 단추로 기본 배치로 되돌린다', (tester) async {
      SystemFonts.instance.debugSet(['Segoe UI', 'Consolas']);
      final panels = await _pump(tester, size: const Size(900, 900), prefs: {'panel_left': ['git']});
      await tester.tap(find.byTooltip('설정').first);
      await tester.pumpAndSettle();
      final button = find.text('기본 배치로 되돌리기');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(panels.isDefaultPlaces, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('새로 고침은 프로젝트 이름 앞, 앱 바에는 설정과 정보만 있다', (tester) async {
    await _pump(tester);
    final refresh = tester.getRect(find.byTooltip('새로 고침').first);
    final bar = tester.getRect(find.byType(WorkspaceBar));
    expect(refresh.top, greaterThanOrEqualTo(bar.bottom));
    expect(refresh.right, lessThanOrEqualTo(tester.getRect(find.byIcon(Icons.arrow_drop_down_rounded)).left));
    expect(find.descendant(of: find.byType(WorkspaceBar), matching: find.byType(IconButton)), findsNWidgets(2));
  });

  testWidgets('패널 켜짐은 저장되지 않아서 항상 좁은 창으로 시작한다', (tester) async {
    await _pump(tester, prefs: {'panel_explorer': true, 'panel_terminal': true}); // 옛 저장값이 있어도
    expect(find.byType(CenterArea), findsNothing);
    expect(find.text('count 0'), findsOneWidget);
  });

  testWidgets('칸은 창이 아니라 패널의 크기를 화면 크기로 본다', (tester) async {
    // Git 칸은 MediaQuery 폭이 840 이상이면 "넓은 창 배치"(왼쪽 레일)로 바뀐다. 창은 넓어도 패널은 440이다.
    final panels = await _pump(tester, docks: [_SizeProbeDock()]);
    expect(find.textContaining('size 1192.0x'), findsOneWidget); // 가운데가 없으면 사이드바를 뺀 전부
    panels.show(PanelId.editor);
    await tester.pumpAndSettle();
    expect(find.textContaining('size 440.0x'), findsOneWidget);
  });

  testWidgets('창을 아주 낮게 줄여도 넘침 오류 대신 사이드바와 패널이 스크롤된다', (tester) async {
    final panels = await _pump(tester, size: const Size(488, 180), docks: [_ProbeDock(), _SizeProbeDock()]);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(Sidebar)).bottom, lessThanOrEqualTo(180));
    panels.show(PanelId.explorer);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    panels.show(PanelId.editor);
    tester.view.physicalSize = const Size(1240, 180);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('창이 아직 좁을 때 가운데를 켜도(창이 넓어지는 중) 넘치지 않는다', (tester) async {
    final panels = await _pump(tester, size: const Size(428, 560), docks: [BranchDock()]);
    panels.show(PanelId.editor);
    await tester.pump();
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(760, 560);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('⌘/Ctrl+Shift+H: 탐색기가 켜지고 검색 쪽이 보이며, "파일" 탭을 누르면 트리로 돌아간다 (단계 18)', (tester) async {
    final panels = await _pump(tester);
    expect(panels.isShown(PanelId.explorer), isFalse);
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    final primary = mac ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft;
    await tester.sendKeyDownEvent(primary);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(primary);
    await tester.pump();
    await tester.pump();
    expect(panels.isShown(PanelId.explorer), isTrue);
    expect(find.byType(ProjectSearchView), findsOneWidget);
    final query = find.byKey(const ValueKey('projectSearchQuery'));
    expect(query.hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('explorerTab.files')));
    await tester.pump();
    expect(query.hitTestable(), findsNothing);
  });

  testWidgets('⌘/Ctrl+Shift+M: 탐색기의 문제 쪽, 빌드 출력의 오류가 목록과 에디터 줄 표시에 나온다 (단계 19)', (tester) async {
    final dir = await tester.runAsync(() => Directory.systemTemp.createTemp('problems_shell_'));
    addTearDown(() => dir!.deleteSync(recursive: true));
    final file = File('${dir!.path}/main.dart');
    await tester.runAsync(() => file.writeAsString('void main() {\n  print(x);\n}\n'));
    final panels = await _pump(tester);
    final shell = tester.state(find.byType(TaskbenchShell));
    final ws = (shell.widget as TaskbenchShell).workspace;

    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    final primary = mac ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft;
    await tester.sendKeyDownEvent(primary);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(primary);
    await tester.pump();
    expect(panels.isShown(PanelId.explorer), isTrue);
    expect(find.byType(ProblemsView), findsOneWidget);
    expect(find.textContaining('문제가 없습니다').hitTestable(), findsOneWidget);
    expect(find.text('문제'), findsOneWidget);

    // 빌드 출력에 오류가 나오면 목록과 탭 글자에 나온다.
    ws.runner.log.start(['flutter', 'build', 'macos'], workingDirectory: dir.path)
      ..append("main.dart:2:9: Error: Undefined name 'x'.\n")
      ..exitCode = 1;
    ws.runner.log.update();
    await tester.pump();
    expect(find.text('문제 1'), findsOneWidget);
    expect(find.text("Undefined name 'x'."), findsOneWidget);

    // 누르면 에디터가 그 파일을 열고, 줄 번호 옆에 표시가 있다.
    panels.show(PanelId.editor);
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text("Undefined name 'x'."));
    });
    // 파일을 읽는 시간은 컴퓨터마다 다르다 — 표시가 나올 때까지 기다린다 (최대 10초).
    for (var i = 0; i < 100 && find.byType(ProblemMarks).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50)); // 커서 깜빡임 타이머까지 지나가게
    }
    final marks = tester.widget<ProblemMarks>(find.byType(ProblemMarks));
    expect(marks.diagnostics.single.line, 2);
    // 둘째 줄 자리에 오류 색의 점 하나를 그린다.
    expect(find.byKey(const ValueKey('problemMarksPaint')), paints..circle(radius: 3.5));
  });
}

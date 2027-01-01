// 만들기 위저드 (docs/RELEASE_WIZARD.md §2): 브랜치와 종류를 고르고, 실행기 화면으로 넘어가고, 막히면 이유를 보인다.

import 'dart:io';

import 'package:daylight_taskbench/core/run_session.dart';
import 'package:daylight_taskbench/docks/branch/branch_dock.dart';
import 'package:daylight_taskbench/docks/branch/ui/branch_dock_body.dart' show branchTabChanges;
import 'package:daylight_taskbench/docks/dock_module.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/ui/shell/make/make_flow.dart';
import 'package:daylight_taskbench/ui/shell/make/make_panel.dart';
import 'package:daylight_taskbench/ui/shell/make/make_records.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'os_screen.dart';
import 'test_support.dart';

class _Dock extends DockModule {
  _Dock(this.id, {this.beta = true});
  @override
  final String id;
  final bool beta;
  bool working = false;
  LocalRun? run;
  String? folder;

  /// 앱을 실행하기 시작했거나(값) 끝났다(null).
  void setRun(LocalRun? value) {
    run = value;
    working = value != null;
    notifyListeners();
  }

  @override
  LocalRun? localRun(Workspace w) => run;
  @override
  String? projectPath(Workspace w) => folder;

  void setWorking(bool value) {
    working = value;
    notifyListeners();
  }

  @override
  IconData get icon => Icons.science_outlined;
  @override
  bool get isRunner => true;
  @override
  String title(AppLocalizations l10n) => '$id runner';
  @override
  bool busy(Workspace w) => working;
  @override
  Widget summary(BuildContext context, Workspace w) => const SizedBox.shrink();
  @override
  Widget body(BuildContext context, Workspace w) => const SizedBox.shrink();
  @override
  String? makeBlocked(AppLocalizations l10n, Workspace w, MakeKind kind) =>
      beta ? null : super.makeBlocked(l10n, w, kind);
  @override
  Widget makeView(BuildContext context, Workspace w, MakeKind kind) => Text('$id makes ${kind.name}');
}

void main() {
  late Directory dir;
  late Workspace ws;
  late MakeFlow flow;
  late BranchDock gitDock;
  late MakeRecords records;
  final gitTabs = <int>[];
  final shownRunners = <String>[];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(WidgetTester tester, List<_Dock> docks, {double width = 380}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    gitTabs.clear();
    shownRunners.clear();
    await tester.runAsync(() async {
      dir = await makeRepo('make');
      await git(dir.path, ['branch', 'feature']);
      ws = await makeWorkspace();
      await ws.open(dir.path);
    });
    flow = MakeFlow(ws);
    gitDock = BranchDock()..attach(ws);
    for (final d in docks) {
      d.folder = ws.root;
    }
    records = MakeRecords(ws, docks);
    var picked = docks.firstOrNull?.id;
    addTearDown(() => tester.runAsync(() async {
      await tester.pumpWidget(const SizedBox());
      flow.dispose();
      gitDock.dispose();
      records.dispose();
      ws.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      deleteTemp(dir);
    }));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => MakePanel(
              flow: flow,
              records: records,
              workspace: ws,
              runners: docks,
              runnerId: picked,
              onRunner: (id) => setState(() => picked = id),
              onShowRunner: shownRunners.add,
              git: gitDock,
              onGitTab: gitTabs.add,
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  final next = find.byKey(const ValueKey('make.next'));
  Finder kind(MakeKind k) => find.byKey(ValueKey('make.${k.name}'));
  bool enabled(WidgetTester tester) => tester.widget<FilledButton>(next).onPressed != null;

  testWidgets('처음은 로컬이고, 고른 종류로 넘어가며 저장소마다 기억한다', (tester) async {
    await pump(tester, [_Dock('a')]);
    expect(find.text('main (지금 브랜치)'), findsOneWidget);
    expect(find.textContaining('마지막 커밋: init'), findsOneWidget);
    expect(flow.kind, MakeKind.local);
    await tester.tap(kind(MakeKind.beta));
    await tester.pump();
    await tester.tap(next);
    await settle(tester);
    expect(find.text('a makes beta'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('make.back')));
    await tester.pump();
    expect(next, findsOneWidget);

    final again = MakeFlow(ws);
    expect(again.kind, MakeKind.beta);
    again.dispose();
    await settle(tester); // 기록을 읽는 git이 끝날 때까지
    expect(tester.takeException(), isNull);
  });

  testWidgets('다른 브랜치를 고르면 전환하고 넘어간다. 커밋하지 않은 변경은 따라간다', (tester) async {
    await pump(tester, [_Dock('a')]);
    await tester.runAsync(() async {
      File('${dir.path}/a.txt').writeAsStringSync('changed');
      await ws.repo!.refresh();
    });
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('make.branch')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('feature').last);
    await tester.pumpAndSettle();
    expect(find.text('[다음]을 누르면 feature 브랜치로 전환합니다.'), findsOneWidget);
    expect(find.textContaining('그대로 가져갑니다'), findsOneWidget);
    await tester.runAsync(() => tester.tap(next));
    await settle(tester);
    expect(find.text('a makes local'), findsOneWidget);
    expect(ws.repo!.status.head, 'feature');
    expect(File('${dir.path}/a.txt').readAsStringSync(), 'changed');
  });

  testWidgets('만들 수 없는 종류는 이유를 보이고 골라지지 않는다. 정식은 릴리스 단계로 간다', (tester) async {
    await pump(tester, [_Dock('a', beta: false), _Dock('b')]);
    expect(find.text('베타는 아직 Flutter 프로젝트만 됩니다.'), findsOneWidget);
    await tester.tap(kind(MakeKind.beta));
    await tester.pump();
    expect(flow.kind, MakeKind.local);

    await tester.tap(find.text('a runner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('b runner').last);
    await tester.pumpAndSettle();
    expect(find.text('베타는 아직 Flutter 프로젝트만 됩니다.'), findsNothing);

    await tester.tap(kind(MakeKind.release));
    await tester.pump();
    await tester.tap(next);
    await settle(tester);
    expect(flow.step, MakeStep.make);
    // 원격이 없는 저장소: 왜 시작할 수 없는지 보인다.
    expect(find.text(lookupAppLocalizations(const Locale('ko')).bdReleaseNeedsRemote), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('make.back')));
    await tester.pump();
    expect(next, findsOneWidget);
    await settle(tester); // 기록을 읽는 git이 끝날 때까지
  });

  testWidgets('빌드할 프로젝트가 없으면 정식만 고를 수 있다', (tester) async {
    await pump(tester, []);
    expect(find.text('이 폴더에서 빌드할 프로젝트를 찾지 못했습니다.'), findsNWidgets(2));
    expect(find.text('다음: 점검'), findsOneWidget);
  });

  testWidgets('만드는 중에는 잠그고 돌아갈 길을 보이며, 끝나면 다음 일을 권한다', (tester) async {
    final a = _Dock('a');
    await pump(tester, [a]);
    await tester.tap(next);
    await settle(tester);
    a.setWorking(true);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('make.back')));
    await tester.pump();
    expect(enabled(tester), isFalse);
    await tester.tap(find.text('진행 보기'));
    await tester.pump();
    expect(find.text('a makes local'), findsOneWidget);

    a.working = false;
    flow.ended('a', const RunEnd(ok: true, what: 'x'));
    await tester.pump();
    await tester.tap(find.text('이어서 베타 만들기'));
    await tester.pump();
    expect(find.text('a makes beta'), findsOneWidget);
    flow.ended('a', const RunEnd(ok: false, what: 'x'));
    await tester.pump();
    expect(find.text('이어서 정식 릴리스'), findsNothing);
    flow.ended('a', const RunEnd(ok: true, what: 'x'));
    await tester.pump();
    await tester.tap(find.text('이어서 정식 릴리스'));
    await tester.pump();
    // 기본 브랜치에 병합됐는지부터 보도록 첫 화면으로 간다.
    expect((flow.step, flow.kind), (MakeStep.choose, MakeKind.release));
    await settle(tester); // 기록을 읽는 git이 끝날 때까지
  });

  testWidgets('정식인데 다른 브랜치면 남은 커밋과 길을 보이고, 커밋하지 않은 변경이 있으면 전환하지 않는다', (tester) async {
    await pump(tester, [_Dock('a')]);
    await tester.runAsync(() async {
      final remote = '${dir.path}/.git/remote.git';
      await git(dir.path, ['init', '-q', '--bare', '-b', 'main', remote]);
      await git(dir.path, ['remote', 'add', 'origin', remote]);
      await git(dir.path, ['push', '-q', '-u', 'origin', 'main']);
      await git(dir.path, ['switch', '-q', 'feature']);
      File('${dir.path}/b.txt').writeAsStringSync('b');
      await git(dir.path, ['add', '-A']);
      await git(dir.path, ['commit', '-q', '-m', 'feat: b']);
      File('${dir.path}/a.txt').writeAsStringSync('changed');
      await ws.repo!.refresh();
    });
    await settle(tester);
    await tester.tap(kind(MakeKind.release));
    await settle(tester);
    expect(find.textContaining('feature의 커밋 1개가 아직 main에 없습니다'), findsOneWidget);
    expect(find.textContaining('먼저 main에 병합하세요'), findsOneWidget);
    expect(find.textContaining('main 브랜치로 전환하지 않습니다'), findsOneWidget);
    expect(enabled(tester), isFalse);
    await tester.tap(find.text('변경 보기'));
    expect(gitTabs, [branchTabChanges]);

    await tester.runAsync(() async {
      await git(dir.path, ['checkout', '-q', '--', '.']);
      await ws.repo!.refresh();
    });
    await settle(tester);
    expect(enabled(tester), isTrue);
    await tester.tap(find.text('대신 베타로 만들기'));
    await tester.pump();
    expect(flow.kind, MakeKind.beta);
    expect(tester.takeException(), isNull);
  });

  testWidgets('실행하고 [확인함]을 눌러야 기록되고, 새 커밋이 생기면 표시가 지워진다', (tester) async {
    final a = _Dock('a');
    await pump(tester, [a]);
    expect(find.textContaining('아직 안 함'), findsNWidgets(2)); // 실행 확인 · 베타
    Finder pill(MakeKind k) => find.descendant(of: kind(k), matching: find.text('다음 할 일'));
    expect(pill(MakeKind.local), findsOneWidget);

    await tester.tap(next);
    await settle(tester);
    await tester.runAsync(() async => a.setRun(LocalRun(folder: dir.path, target: 'Mac', builds: true, launches: true)));
    await settle(tester);
    final confirm = find.byKey(const ValueKey('make.confirm'));
    expect(confirm, findsOneWidget);
    await tester.runAsync(() => tester.tap(confirm));
    await settle(tester);
    expect(confirm, findsNothing);
    expect(find.text('실행 확인을 남겼습니다.'), findsOneWidget);
    expect(find.text('이어서 베타 만들기'), findsNothing); // 아직 도는 중
    await tester.runAsync(() async => a.setRun(null)); // 멈췄다
    await tester.pump();
    expect(find.text('이어서 베타 만들기'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('make.back')));
    await settle(tester);
    expect(find.textContaining('Mac · 방금'), findsOneWidget);
    expect(pill(MakeKind.beta), findsOneWidget);

    await tester.runAsync(() async {
      File('${dir.path}/a.txt').writeAsStringSync('b');
      await git(dir.path, ['commit', '-qam', 'fix: b']);
      await ws.repo!.refresh();
    });
    await settle(tester);
    expect(find.textContaining('커밋 1개 전 (Mac · 방금)'), findsOneWidget);
    expect(pill(MakeKind.local), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('다른 실행기가 도는 중이면 그 칸을 보여 준다', (tester) async {
    final b = _Dock('b');
    await pump(tester, [_Dock('a'), b], width: 320);
    b.setWorking(true);
    await tester.pump();
    await tester.tap(find.text('진행 보기'));
    expect(shownRunners, ['b']);
    expect(tester.takeException(), isNull);
  });
}

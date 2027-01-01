// 알림 저장소와, 메시지가 알림에 남는지 (docs/SIDEBAR_LAYOUT.md §2.6).

import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/core/notice_center.dart';
import 'package:daylight_taskbench/core/run_session.dart';
import 'package:daylight_taskbench/docks/branch/ui/widgets.dart';
import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/editor/editor_host.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/ui/shell/notice_panel.dart';
import 'package:daylight_taskbench/workspace/workspace_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

class _Step implements RunStep {
  const _Step(this.args);
  @override
  final List<String> args;
  @override
  String? get workingDirectory => null;
  @override
  Map<String, String> get environment => const {};
  @override
  bool get interactive => false;
}

Widget _app(Widget home) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: home),
);

void main() {
  group('NoticeCenter', () {
    test('최근 것이 앞이고, 잇따른 같은 메시지는 횟수로 합친다', () {
      var now = DateTime(2027, 1, 1, 9);
      final c = NoticeCenter(now: () => now)..add(NoticeKind.failure, 'Push 실패', detail: 'a', project: 'p');
      c.markAllRead();
      now = DateTime(2027, 1, 1, 10);
      c.add(NoticeKind.failure, 'Push 실패', detail: 'b', project: 'p');
      expect(c.items, hasLength(1));
      expect([c.items.first.count, c.items.first.detail, c.items.first.time.hour], [2, 'b', 10]);
      expect(c.unread, 1); // 다시 일어났으니 안 읽은 것이다
      c
        ..add(NoticeKind.done, '올렸습니다', project: 'p')
        ..add(NoticeKind.failure, 'Push 실패', project: 'p')
        ..add(NoticeKind.failure, 'Push 실패', project: 'q'); // 다른 프로젝트는 합치지 않는다
      expect([for (final n in c.items) '${n.text} ${n.project} ${n.count}'], ['Push 실패 q 1', 'Push 실패 p 1', '올렸습니다 p 1', 'Push 실패 p 2']);
    });

    test('100건까지만, 긴 원문은 끝부분만 남긴다', () {
      final c = NoticeCenter();
      for (var i = 0; i < 130; i++) {
        c.add(NoticeKind.done, '$i');
      }
      expect(c.items, hasLength(NoticeCenter.capacity));
      expect([c.items.first.text, c.items.last.text], ['129', '30']);
      c.add(NoticeKind.failure, 'x', detail: '${'a' * 30000}END');
      expect(c.items.first.detail.length, NoticeCenter.maxDetailChars);
      expect(c.items.first.detail, endsWith('END'));
    });

    test('읽음, 하나 지우기, 모두 지우기', () {
      final c = NoticeCenter()
        ..add(NoticeKind.done, 'a')
        ..add(NoticeKind.done, 'b');
      var calls = 0;
      c.addListener(() => calls++);
      c
        ..markAllRead()
        ..markAllRead();
      expect([c.unread, calls], [0, 1]);
      c.remove(c.items.first.id);
      expect(c.items.single.text, 'a');
      c
        ..clear()
        ..clear();
      expect([c.items.length, calls], [0, 3]);
    });
  });

  test('RunEnd: 멈춘 것은 없고, 실패면 실패한 명령과 출력이다', () {
    const steps = [_Step(['flutter', 'build', 'macos']), _Step(['open', 'a b.app'])];
    expect(RunEnd.of(const RunSessionResult(cancelled: true), steps), isNull);
    final done = RunEnd.of(const RunSessionResult(), steps, folder: '/w/app')!;
    expect([done.ok, done.what, done.folder], [true, 'flutter build macos', '/w/app']);
    final failed = RunEnd.of(const RunSessionResult(failedIndex: 1, failedResult: CommandResult(1, '', 'boom')), steps)!;
    expect([failed.ok, failed.what, failed.output], [false, "open 'a b.app'", 'boom']);
  });

  test('편집기 메시지: 하지 못한 일은 남기고, 방금 누른 것의 답은 남기지 않는다', () {
    expect(editorNoticeKind(EditorMessageKind.saveFailed), NoticeKind.failure);
    expect(editorNoticeKind(EditorMessageKind.diskChangedSaveBlocked), NoticeKind.warning);
    expect(editorNoticeKind(EditorMessageKind.renamed), NoticeKind.done);
    for (final k in [EditorMessageKind.noDefinition, EditorMessageKind.formatJsonInvalid, EditorMessageKind.alreadyFormatted]) {
      expect(editorNoticeKind(k), isNull);
    }
  });

  testWidgets('showDone·showCommandError 가 알림에 남고, record 를 끄면 남지 않는다. 범위가 없어도 멈추지 않는다', (tester) async {
    final ws = await makeWorkspace();
    late BuildContext context;
    final home = Builder(builder: (c) {
      context = c;
      return const SizedBox();
    });
    await tester.pumpWidget(WorkspaceScope(workspace: ws, child: _app(home)));
    showDone(context, '올렸습니다');
    showDone(context, '복사했습니다', record: false);
    showCommandError(context, const CommandResult(1, '', 'fatal: weird thing'));
    expect([for (final n in ws.notices.items) n.kind], [NoticeKind.failure, NoticeKind.done]);
    expect(ws.notices.items.first.detail, 'fatal: weird thing');
    await tester.pumpWidget(_app(home));
    showDone(context, '올렸습니다');
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(ws.notices.items, hasLength(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('패널: 열면 읽은 것이 되고, 원문을 펴고, 하나씩 또는 모두 지운다', (tester) async {
    tester.view
      ..physicalSize = const Size(364, 480)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = NoticeCenter()
      ..add(NoticeKind.done, '올렸습니다', project: 'my_app')
      ..add(NoticeKind.failure, '원격에 새 커밋이 있어 올리지 못했습니다. 먼저 Pull 하세요.', detail: 'rejected\n${'long ' * 80}', project: 'a_project_with_a_very_long_name_indeed')
      ..add(NoticeKind.failure, '원격에 새 커밋이 있어 올리지 못했습니다. 먼저 Pull 하세요.', detail: 'rejected\n${'long ' * 80}', project: 'a_project_with_a_very_long_name_indeed');
    await tester.pumpWidget(_app(NoticePanel(notices: c)));
    await tester.pumpAndSettle();
    expect(c.unread, 0);
    expect(find.textContaining('2번'), findsOneWidget);
    expect(find.textContaining('my_app'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
    await tester.tap(find.text('원문 보기'));
    await tester.pumpAndSettle();
    expect(find.byType(SelectableText), findsOneWidget);
    expect(tester.takeException(), isNull);
    c.add(NoticeKind.warning, '보는 중에 온 것');
    await tester.pumpAndSettle();
    expect(c.unread, 0);
    await tester.tap(find.byTooltip('이 알림 지우기').first);
    await tester.pumpAndSettle();
    expect(find.text('보는 중에 온 것'), findsNothing);
    expect(find.byType(SelectableText), findsOneWidget); // 펴 둔 것은 그대로다
    await tester.tap(find.byTooltip('모두 지우기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('아직 알림이 없습니다'), findsOneWidget);
  });
}

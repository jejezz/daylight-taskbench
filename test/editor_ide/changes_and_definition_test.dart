// 변경 표시·되돌리기·바뀐 곳 이동·정의로 이동·짝 파일·개요 (PLAN.md 단계 20) — 컨트롤러와 에디터 화면.

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/editor/change_marks.dart';
import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/editor/editor_host.dart';
import 'package:daylight_taskbench/editor/line_diff.dart';
import 'package:daylight_taskbench/editor/symbol_index.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/workspace/head_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late String root;
  final sep = Platform.pathSeparator;
  String p(String rel) => '$root$sep${rel.replaceAll('/', sep)}';
  File write(String rel, String text) => File(p(rel))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('changes_');
    root = dir.resolveSymbolicLinksSync();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  DiffHunk h(int os, int oc, int ns, int nc) => DiffHunk(oldStart: os, oldCount: oc, newStart: ns, newCount: nc);

  group('컨트롤러', () {
    late EditorController c;
    var base = <String, String?>{};
    setUp(() {
      base = {};
      c = EditorController(baseTextOf: (path) async => base[path], rootOf: () => root, symbols: SymbolIndex());
    });
    tearDown(() => c.dispose());

    test('열면 HEAD 와 비교하고, 고치면 다시 비교한다', () async {
      write('a.txt', 'one\ntwo\nthree\n');
      base[p('a.txt')] = 'one\nTWO\nthree\n';
      await c.openFile(p('a.txt'));
      final tab = c.activeTab!;
      await Future<void>.delayed(Duration.zero);
      expect(tab.changes.value, [h(1, 1, 1, 1)]);
      tab.controller.text = 'one\nTWO\nthree\n';
      tab.updateChanges();
      expect(tab.changes.value, isEmpty);
    });

    test('HEAD 글이 없으면(Git 밖·새 파일) 표시가 없다', () async {
      write('a.txt', 'x\n');
      await c.openFile(p('a.txt'));
      await Future<void>.delayed(Duration.zero);
      expect(c.activeTab!.baseLines, isNull);
      expect(c.activeTab!.changes.value, isEmpty);
    });

    test('되돌리기: 고친 줄·더한 줄·지운 줄·끝에서 더한 줄, 되돌리기 한 번으로 취소', () async {
      const head = 'a\nb\nc\nd\n';
      write('a.txt', head);
      base[p('a.txt')] = head;
      await c.openFile(p('a.txt'));
      await Future<void>.delayed(Duration.zero);
      final tab = c.activeTab!;
      final t = tab.controller;

      t.text = 'a\nB\nc\nd\n';
      tab.updateChanges();
      c.revertHunk(tab, tab.changes.value.single);
      expect(t.text, head);

      t.text = 'a\nnew\nb\nc\nd\n';
      tab.updateChanges();
      c.revertHunk(tab, tab.changes.value.single);
      expect(t.text, head);

      t.text = 'a\nd\n';
      tab.updateChanges();
      c.revertHunk(tab, tab.changes.value.single);
      expect(t.text, head);

      t.text = 'a\nb\nc\nd\nmore\n';
      tab.updateChanges();
      c.revertHunk(tab, tab.changes.value.single);
      expect(t.text, head);

      t.text = 'z\nb\nc\nd\n';
      tab.updateChanges();
      c.revertHunk(tab, tab.changes.value.single);
      expect(t.text, head);
      t.undo();
      expect(t.text, 'z\nb\nc\nd\n');
    });

    test('바뀐 곳 이동: 다음·이전, 끝에서 처음으로', () async {
      write('a.txt', '1\nX\n3\n4\n5\nY\n7\n');
      base[p('a.txt')] = '1\n2\n3\n4\n5\n6\n7\n';
      await c.openFile(p('a.txt'));
      await Future<void>.delayed(Duration.zero);
      final tab = c.activeTab!;
      expect(c.goToChange(tab, forward: true)!.newStart, 1);
      expect(tab.controller.selection.extentIndex, 1);
      expect(c.goToChange(tab, forward: true)!.newStart, 5);
      expect(c.goToChange(tab, forward: true)!.newStart, 1); // 돈다
      expect(c.goToChange(tab, forward: false)!.newStart, 5);
    });

    test('바뀐 곳이 없으면 알린다', () async {
      write('a.txt', 'x\n');
      base[p('a.txt')] = 'x\n';
      await c.openFile(p('a.txt'));
      await Future<void>.delayed(Duration.zero);
      expect(c.goToChange(c.activeTab!, forward: true), isNull);
      expect(c.message?.kind, EditorMessageKind.noChanges);
    });

    test('정의 찾기: 다른 파일, 없으면 그 낱말로 알린다', () async {
      write('lib/model.dart', 'class User {}\n');
      write('lib/main.dart', 'void main() {\n  User();\n  nothing();\n}\n');
      await c.openFile(p('lib/main.dart'));
      final tab = c.activeTab!;
      tab.controller.selection = const CodeLineSelection.collapsed(index: 1, offset: 3);
      final r = await c.definitionsAt(tab);
      expect(r.single.path, p('lib/model.dart'));
      tab.controller.selection = const CodeLineSelection.collapsed(index: 2, offset: 4);
      expect(await c.definitionsAt(tab), isEmpty);
      expect((c.message?.kind, c.message?.arg), (EditorMessageKind.noDefinition, 'nothing'));
    });

    test('짝 파일: 있으면 열고, 없으면 알린다', () async {
      write('Views/Main.axaml', '<Window/>');
      write('Views/Main.axaml.cs', 'class Main {}');
      await c.openFile(p('Views/Main.axaml'));
      await c.openCompanion(c.activeTab!);
      expect(c.activeTab!.path, p('Views/Main.axaml.cs'));
      write('README.md', '#');
      await c.openFile(p('README.md'));
      await c.openCompanion(c.activeTab!);
      expect(c.message?.kind, EditorMessageKind.noCompanion);
    });
  });

  test('headTextOf: 진짜 git — 커밋된 글, 커밋 안 된 파일·저장소 밖은 null', () async {
    final runner = CommandRunner(log: CommandLog(), path: Platform.environment['PATH'] ?? '');
    Future<void> git(List<String> args) async {
      final r = await runner.run(['git', ...args], workingDirectory: root, quiet: true);
      expect(r.ok, isTrue, reason: r.combined);
    }

    expect(await headTextOf(runner, p('a.txt')), isNull); // 저장소가 아니다
    await git(['init', '-q']);
    await git(['config', 'user.email', 't@example.com']);
    await git(['config', 'user.name', 't']);
    write('sub/a b.txt', 'committed\n');
    await git(['add', '.']);
    await git(['commit', '-q', '-m', 'x']);
    write('sub/a b.txt', 'edited\n');
    write('sub/new.txt', 'new\n');
    expect(await headTextOf(runner, p('sub/a b.txt')), 'committed\n');
    expect(await headTextOf(runner, p('sub/new.txt')), isNull);
    expect(runner.log.entries, isEmpty, reason: '기록에 남기지 않는다');
  });

  group('에디터 화면', () {
    late EditorController c;
    setUp(() => c = EditorController(baseTextOf: (path) async => 'one\ntwo\nthree\n', rootOf: () => root, symbols: SymbolIndex()));
    tearDown(() => c.dispose());

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: EditorHost(controller: c)),
      ));
      await settle(tester);
    }

    testWidgets('바뀐 줄에 띠를 그리고, 누르면 옛 글·새 글을 보이고 되돌린다', (tester) async {
      await pump(tester);
      final file = write('a.txt', 'one\nTWO\nthree\n');
      await tester.runAsync(() => c.openFile(file.path));
      await settle(tester);
      final tab = c.activeTab!;
      expect(tab.changes.value, [h(1, 1, 1, 1)]);
      expect(find.byKey(const ValueKey('changeMarksPaint')), paints..rect());

      // 둘째 줄 높이의 띠를 누른다.
      final marks = tester.getRect(find.byType(ChangeMarks));
      // 줄 위치는 편집기가 알려 준 값에서 찾는다.
      final para = (tester.widget<ChangeMarks>(find.byType(ChangeMarks)).indicator.value!.paragraphs)
          .firstWhere((e) => e.index == 1);
      final at = Offset(marks.center.dx, marks.top + para.top + para.height / 2);
      await tester.tapAt(at);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('2번째 줄의 바뀐 곳 (1/1)'), findsOneWidget);
      expect(find.text('− two'), findsOneWidget);
      expect(find.text('+ TWO'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('changeRevert')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tab.controller.text, 'one\ntwo\nthree\n');
      expect(tab.changes.value, isEmpty);
    });

    testWidgets('F12 로 다른 파일의 정의를 열고, 개요(⌘/Ctrl+Shift+.)는 @ 목록을 보인다', (tester) async {
      await pump(tester);
      write('lib/model.dart', 'class User {}\n');
      final main = write('lib/main.dart', 'void main() {\n  User();\n}\nvoid helper() {}\n');
      await tester.runAsync(() => c.openFile(main.path));
      await settle(tester);
      final tab = c.activeTab!;
      c.goTo(tab, 2, 4);
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.f12);
      await settle(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await settle(tester);
      expect(c.activeTab!.path, p('lib/model.dart'));

      c.selectTab(0);
      await settle(tester);
      c.activeTab!.focusNode.requestFocus();
      await tester.pump();
      final mac = defaultTargetPlatform == TargetPlatform.macOS;
      final primary = mac ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft;
      await tester.sendKeyDownEvent(primary);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.period);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(primary);
      await settle(tester);
      expect(find.text('main'), findsOneWidget);
      expect(find.text('helper'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '@help');
      await tester.pump();
      expect(find.text('main'), findsNothing);
      await tester.tap(find.text('helper'));
      await settle(tester);
      expect(c.activeTab!.controller.selection.extentIndex, 3);
    });
  });
}


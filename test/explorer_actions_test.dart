// 탐색기 패널의 파일 작업을 화면에서 끝까지: 오른쪽 단추 메뉴, 이름 바꾸기, 복사·붙여넣기, 삭제, 새 폴더, 새 파일.

import 'dart:io';

import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/explorer/explorer_panel.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/workspace/git_state.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'test_support.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump();
  }
}

void main() {
  late Directory root;
  late EditorController editor;
  setUp(() {
    root = Directory.systemTemp.createTempSync('xplr_');
    File(p.join(root.path, 'a.txt')).writeAsStringSync('A');
    Directory(p.join(root.path, 'sub')).createSync();
    editor = EditorController();
  });
  tearDown(() {
    editor.dispose();
    root.deleteSync(recursive: true);
  });

  Future<void> pumpPanel(WidgetTester tester, {VoidCallback? onNew}) async {
    tester.view.physicalSize = const Size(500, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ws = await makeWorkspace();
    addTearDown(ws.dispose);
    ws.attachForTest(FakeGitStateSource(GitState(root: root.path, branch: 'main', sha: 'a1')));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ExplorerPanel(workspace: ws, onOpenFile: (_) {}, editor: editor, onNewUntitled: onNew),
        ),
      ),
    );
    await _settle(tester);
  }

  Future<void> rightClick(WidgetTester tester, String text) async {
    final g = await tester.startGesture(tester.getCenter(find.text(text)), buttons: kSecondaryMouseButton);
    await g.up();
    await tester.pumpAndSettle();
  }

  testWidgets('메뉴는 오른쪽 단추를 뗄 때 줄의 것 하나만 열린다', (tester) async {
    await pumpPanel(tester);
    final g = await tester.startGesture(tester.getCenter(find.text('a.txt')), buttons: kSecondaryMouseButton);
    // 누름(tapDown)에 열면 겹친 감지기(줄 + 빈 곳)가 둘 다 열 수 있다.
    await tester.pump(kPressTimeout * 2);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('경로 복사'), findsNothing);
    await g.up();
    await tester.pumpAndSettle();
    expect(find.text('경로 복사'), findsOneWidget);
    expect(find.text('이름 바꾸기'), findsOneWidget);
  });

  testWidgets('메뉴 → 이름 바꾸기: 파일이 바뀐 이름으로 보이고, 열린 탭 경로도 따라간다', (tester) async {
    await pumpPanel(tester);
    await tester.runAsync(() => editor.openFile(p.join(root.path, 'a.txt')));
    await rightClick(tester, 'a.txt');
    await tester.tap(find.text('이름 바꾸기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'renamed.txt');
    await tester.tap(find.widgetWithText(FilledButton, '바꾸기'));
    await _settle(tester);
    await tester.pumpAndSettle();
    await _settle(tester);
    expect(File(p.join(root.path, 'renamed.txt')).existsSync(), isTrue);
    expect(File(p.join(root.path, 'a.txt')).existsSync(), isFalse);
    expect(find.text('renamed.txt'), findsOneWidget);
    expect(editor.tabs.single.path, p.join(root.path, 'renamed.txt'));
  });

  testWidgets('복사 → 폴더에 붙여넣기', (tester) async {
    await pumpPanel(tester);
    await rightClick(tester, 'a.txt');
    await tester.tap(find.text('복사'));
    await tester.pumpAndSettle();
    await rightClick(tester, 'sub');
    await tester.tap(find.text('붙여넣기'));
    await _settle(tester);
    await tester.pumpAndSettle();
    expect(File(p.join(root.path, 'sub', 'a.txt')).readAsStringSync(), 'A');
    expect(File(p.join(root.path, 'a.txt')).existsSync(), isTrue);
  });

  testWidgets('잘라내기 → 붙여넣기는 옮긴다. 이름이 겹치면 묻고 둘 다 둔다', (tester) async {
    File(p.join(root.path, 'sub', 'a.txt')).writeAsStringSync('old');
    await pumpPanel(tester);
    await rightClick(tester, 'a.txt');
    await tester.tap(find.text('잘라내기'));
    await tester.pumpAndSettle();
    await rightClick(tester, 'sub');
    await tester.tap(find.text('붙여넣기'));
    await _settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('같은 이름이 이미 있습니다'), findsOneWidget);
    await tester.tap(find.text('둘 다 두기'));
    await _settle(tester);
    await tester.pumpAndSettle();
    expect(File(p.join(root.path, 'a.txt')).existsSync(), isFalse);
    expect(File(p.join(root.path, 'sub', 'a.txt')).readAsStringSync(), 'old');
    expect(File(p.join(root.path, 'sub', 'a copy.txt')).readAsStringSync(), 'A');
  });

  testWidgets('F2 와 Delete 키: 이름 바꾸기 창, 삭제 확인 창 (취소하면 그대로)', (tester) async {
    await pumpPanel(tester);
    await tester.tap(find.text('a.txt'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    expect(find.text('이름 바꾸기'), findsWidgets);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await _settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('a.txt 삭제'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(File(p.join(root.path, 'a.txt')).existsSync(), isTrue);
  });

  testWidgets('삭제: 확인하면 지우고, 열려 있던 탭은 닫힌다 (휴지통이 없는 시험 환경에서는 영구 삭제)', (tester) async {
    await pumpPanel(tester);
    await tester.runAsync(() => editor.openFile(p.join(root.path, 'a.txt')));
    await rightClick(tester, 'a.txt');
    await tester.tap(find.text('삭제'));
    await _settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '삭제'));
    await _settle(tester);
    await tester.pumpAndSettle();
    expect(File(p.join(root.path, 'a.txt')).existsSync(), isFalse);
    expect(editor.tabs, isEmpty);
    expect(find.text('a.txt'), findsNothing);
  });

  testWidgets('새 폴더 만들기', (tester) async {
    await pumpPanel(tester);
    await rightClick(tester, 'sub');
    await tester.tap(find.text('새 폴더…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'inner');
    await tester.tap(find.widgetWithText(FilledButton, '만들기'));
    await _settle(tester);
    await tester.pumpAndSettle();
    expect(Directory(p.join(root.path, 'sub', 'inner')).existsSync(), isTrue);
  });

  testWidgets('머리줄 새 파일: 이름을 묻지 않고 제목 없는 탭 열기를 요청한다', (tester) async {
    var called = 0;
    await pumpPanel(tester, onNew: () => called++);
    await tester.tap(find.byIcon(Icons.note_add_outlined));
    await tester.pumpAndSettle();
    expect(called, 1);
    expect(find.byType(AlertDialog), findsNothing);
  });
}

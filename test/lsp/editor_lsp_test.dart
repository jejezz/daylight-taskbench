// 에디터 + 언어 서버 (PLAN.md 단계 21): 글 맞추기, 정의(서버 먼저), 이름 바꾸기(열린 탭·디스크), 완성 창, 호버, 화면 자리 계산.
// 서버는 가짜(메모리 안) — 진짜 Dart 서버와의 대화는 dart_server_test 가 본다.

import 'dart:io';

import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/editor/editor_geometry.dart';
import 'package:daylight_taskbench/editor/editor_host.dart';
import 'package:daylight_taskbench/editor/editor_theme.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/lsp/language_server_spec.dart';
import 'package:daylight_taskbench/lsp/lsp_manager.dart';
import 'package:daylight_taskbench/lsp/lsp_types.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';

import '../path_support.dart';
import 'fake_server.dart';

const _spec = LanguageServerSpec(id: 'x', label: 'X', languageIdByExtension: {'.x': 'xlang'}, command: ['x-ls']);

Map<String, Object?> _range(int l, int c, int l2, int c2) => {
  'start': {'line': l, 'character': c},
  'end': {'line': l2, 'character': c2},
};

// re_editor 는 Android·iOS 에서 단축키 대신 모바일 키 처리를 쓴다 — 데스크톱 길을 보려면 macOS 로.
final _mac = TargetPlatformVariant.only(TargetPlatform.macOS);

void main() {
  late Directory dir;
  late String root;
  late FakeLspServer fake;
  late LspManager lsp;
  late EditorController c;
  String p(String rel) => '$root/$rel';
  File write(String rel, String text) => File(p(rel))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('editor_lsp_');
    root = dir.resolveSymbolicLinksSync();
    fake = FakeLspServer(
      capabilities: {
        'renameProvider': true,
        'completionProvider': {'triggerCharacters': ['.']},
      },
      handlers: {
        'textDocument/definition': (_) => {'uri': pathToUri(p('model.x')), 'range': _range(3, 6, 3, 10)},
        'textDocument/hover': (_) => {'contents': {'kind': 'markdown', 'value': '```x\nvoid greet()\n```\nSays hi.'}},
        'textDocument/completion': (_) => {
          'isIncomplete': false,
          'items': [
            {'label': 'greet()', 'kind': 2, 'insertText': r'greet($1)', 'insertTextFormat': 2, 'filterText': 'greet', 'detail': 'void'},
            {'label': 'goodbye', 'kind': 5, 'detail': 'String'},
            {'label': 'name', 'kind': 5},
          ],
        },
        'textDocument/rename': (params) {
          final name = (params as Map)['newName'];
          return {
            'changes': {
              pathToUri(p('main.x')): [
                {'range': _range(0, 0, 0, 4), 'newText': name},
              ],
              pathToUri(p('model.x')): [
                {'range': _range(0, 6, 0, 10), 'newText': name},
              ],
            },
          };
        },
      },
    );
    lsp = LspManager(specsOf: () => [_spec], rootOf: () => root, connect: (s, r) async => fake.transport());
    c = EditorController(rootOf: () => root, lsp: lsp);
  });
  tearDown(() async {
    c.dispose();
    await lsp.reset();
    dir.deleteSync(recursive: true);
  });

  group('컨트롤러', () {
    test('열기·고치기(모아서)·저장·닫기를 서버에 알린다', () async {
      final f = write('main.x', 'User u;\n');
      await c.openFile(f.path);
      await pumpEventQueue();
      final tab = c.activeTab!;
      tab.controller.text = 'User v;\n';
      tab.controller.text = 'User w;\n';
      await Future<void>.delayed(EditorController.lspChangeDelay + const Duration(milliseconds: 50));
      await c.save(tab);
      c.closeTab(0);
      await pumpEventQueue();
      expect(fake.methods.where((m) => m.startsWith('textDocument/')).toList(),
          ['textDocument/didOpen', 'textDocument/didChange', 'textDocument/didSave', 'textDocument/didClose']);
      final change = fake.received.firstWhere((m) => m['method'] == 'textDocument/didChange')['params'] as Map;
      expect(((change['contentChanges'] as List).single as Map)['text'], 'User w;\n');
    });

    test('정의는 서버에 먼저 묻는다 (0부터 → 1부터)', () async {
      final f = write('main.x', 'User u;\n');
      await c.openFile(f.path);
      final found = await c.definitionsAt(c.activeTab!);
      expect(found.map((t) => (slashed(t.path), t.line, t.column)), [(slashed(p('model.x')), 4, 7)]);
    });

    test('이름 바꾸기: 열린 탭은 글만(되돌리기 가능), 아닌 파일은 디스크', () async {
      final f = write('main.x', 'User u;\n');
      write('model.x', 'class User {}\n');
      await c.openFile(f.path);
      final tab = c.activeTab!;
      expect(await c.renameAt(tab, 'Person'), isTrue);
      expect(tab.controller.text, 'Person u;\n');
      expect(tab.dirty, isTrue);
      expect(File(p('model.x')).readAsStringSync(), 'class Person {}\n');
      expect(c.message!.kind, EditorMessageKind.renamed);
      tab.controller.undo();
      expect(tab.controller.text, 'User u;\n');
    });

    test('서버가 이름 바꾸기를 못 하면 알린다', () async {
      final f = write('main.x', 'User u;\n');
      fake.handlers['textDocument/rename'] = (_) => null;
      await c.openFile(f.path);
      expect(await c.renameAt(c.activeTab!, 'Person'), isFalse);
      expect(c.message!.kind, EditorMessageKind.renameUnavailable);
    });
  });

  group('화면', () {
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

    Future<void> open(WidgetTester tester, String text) async {
      final f = write('main.x', text);
      await tester.runAsync(() => c.openFile(f.path));
      await settle(tester);
      c.activeTab!.focusNode.requestFocus();
      await settle(tester);
    }

    EditorGeometry geometry(WidgetTester tester) {
      final row = find.ancestor(of: find.byType(DefaultCodeLineNumber), matching: find.byType(Row)).first;
      final key = tester.widget<Row>(row).key! as GlobalKey;
      final number = tester.widget<DefaultCodeLineNumber>(find.byType(DefaultCodeLineNumber));
      return EditorGeometry(
        indicatorKey: key,
        indicator: number.notifier,
        horizontal: ScrollController(),
        textStyle: editorTextStyle(tester.element(find.byType(DefaultCodeLineNumber))),
        textInset: AppSpacing.sm,
        lineText: (i) => c.activeTab!.controller.codeLines[i].text,
      );
    }

    testWidgets('계산한 글자 자리를 누르면 편집기 커서가 그 자리에 간다 (자리 계산이 맞다)', (tester) async {
      await pump(tester);
      await open(tester, 'first line\n  second.line here\n');
      final g = geometry(tester);
      final (at, height) = g.caretAt(1, 9)!;
      expect(g.positionAt(at + Offset(2, height / 2)), (1, 9));
      await tester.tapAt(at + Offset(1, height / 2));
      await settle(tester);
      final sel = c.activeTab!.controller.selection;
      expect((sel.extentIndex, sel.extentOffset), (1, 9));
    }, variant: _mac);

    testWidgets('낱말을 치면 완성 창이 뜨고, 더 치면 걸러지고, ↓·Enter 로 넣는다 (snippet 은 괄호 안에 커서)', (tester) async {
      await pump(tester);
      await open(tester, 'u.\n');
      final tab = c.activeTab!;
      tab.controller.selection = const CodeLineSelection.collapsed(index: 0, offset: 2);
      tab.controller.replaceSelection('g');
      await settle(tester);
      expect(find.byKey(const ValueKey('completionPopup')), findsOneWidget);
      expect(find.text('greet()'), findsOneWidget);
      expect(find.text('goodbye'), findsOneWidget);
      expect(find.text('name'), findsNothing);
      tab.controller.replaceSelection('o');
      await settle(tester);
      expect(find.text('greet()'), findsNothing);
      expect(find.text('goodbye'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await settle(tester);
      expect(tab.controller.text, 'u.g\n');
      expect(find.text('greet()'), findsOneWidget);
      // 순서는 goodbye, greet() — ↓↓ 로 한 바퀴 돌아 처음으로, ↑ 로 마지막(greet()).
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(tab.controller.text, 'u.greet()\n');
      expect(tab.controller.selection.extentOffset, 8);
      expect(find.byKey(const ValueKey('completionPopup')), findsNothing);
    }, variant: _mac);

    testWidgets('Esc 는 창을 닫고, Ctrl+Space 는 바로 연다, 점(트리거)을 치면 연다', (tester) async {
      await pump(tester);
      await open(tester, 'x = \n');
      final tab = c.activeTab!;
      tab.controller.selection = const CodeLineSelection.collapsed(index: 0, offset: 4);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester);
      expect(find.byKey(const ValueKey('completionPopup')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.byKey(const ValueKey('completionPopup')), findsNothing);
      tab.controller.replaceSelection('.');
      await settle(tester);
      expect(find.byKey(const ValueKey('completionPopup')), findsOneWidget);
      final trigger = fake.received.lastWhere((m) => m['method'] == 'textDocument/completion')['params'] as Map;
      expect(trigger['context'], {'triggerKind': 2, 'triggerCharacter': '.'});
      // Enter 가 아닌 줄바꿈은 창이 닫힌 뒤 편집기에 간다.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(tab.controller.text, 'x = .\n\n');
    }, variant: _mac);

    testWidgets('마우스를 낱말 위에 두면 호버 창, 서버 상태가 도구 줄에 보인다', (tester) async {
      await pump(tester);
      await open(tester, 'greet();\n');
      expect(find.byKey(const ValueKey('lspStatus')), findsOneWidget);
      final g = geometry(tester);
      final (at, height) = g.caretAt(0, 2)!;
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(at + Offset(2, height / 2));
      await tester.pump(const Duration(milliseconds: 600));
      await settle(tester);
      expect(find.byKey(const ValueKey('hoverPopup')), findsOneWidget);
      expect(find.textContaining('void greet()'), findsOneWidget);
      expect(find.textContaining('Says hi.'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byKey(const ValueKey('hoverPopup')), findsNothing);
    }, variant: _mac);

    testWidgets('F2 로 이름 바꾸기 창을 열고 바꾼다', (tester) async {
      await pump(tester);
      write('model.x', 'class User {}\n');
      await open(tester, 'User u;\n');
      await tester.sendKeyEvent(LogicalKeyboardKey.f2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('이름 바꾸기'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('renameField')), 'Person');
      await tester.tap(find.text('바꾸기'));
      await tester.pump();
      await settle(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await settle(tester);
      expect(c.activeTab!.controller.text, 'Person u;\n');
      expect(File(p('model.x')).readAsStringSync(), 'class Person {}\n');
    }, variant: _mac);
  });
}

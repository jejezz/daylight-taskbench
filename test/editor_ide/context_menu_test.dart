// 편집기 오른쪽 단추 메뉴 — 명령 표(쓸 수 있는 조건·키 글자)와 화면.

import 'dart:io';

import 'package:daylight_taskbench/editor/editor_commands.dart';
import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/editor/editor_host.dart';
import 'package:daylight_taskbench/editor/symbol_index.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late EditorController c;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('menu_');
    c = EditorController(baseTextOf: (path) async => null, rootOf: () => dir.path, symbols: SymbolIndex());
  });
  tearDown(() {
    c.dispose();
    dir.deleteSync(recursive: true);
  });

  // re_editor 는 데스크톱에서만 오른쪽 단추를 메뉴로 넘긴다 (테스트의 기본 대상은 android).
  final windows = TargetPlatformVariant.only(TargetPlatform.windows);

  test('키 글자', () {
    const a = SingleActivator(LogicalKeyboardKey.period, control: true, shift: true);
    expect(activatorLabel(a, mac: false), 'Ctrl+Shift+.');
    expect(activatorLabel(const SingleActivator(LogicalKeyboardKey.arrowDown, alt: true), mac: false), 'Alt+↓');
    expect(activatorLabel(const SingleActivator(LogicalKeyboardKey.f12), mac: false), 'F12');
    expect(activatorLabel(const SingleActivator(LogicalKeyboardKey.slash, meta: true), mac: true), '⌘/');
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester, String name, String text) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: EditorHost(controller: c)),
    ));
    final file = File('${dir.path}${Platform.pathSeparator}$name')..writeAsStringSync(text);
    await tester.runAsync(() => c.openFile(file.path));
    await settle(tester);
  }

  Future<void> rightClick(WidgetTester tester) async {
    final box = tester.getRect(find.byType(CodeEditor));
    // 첫 줄의 글 끝 너머 — 커서는 그 줄 끝으로 간다.
    await tester.tapAt(Offset(box.right - 80, box.top + 16), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await settle(tester);
  }

  PopupMenuItem<EditorCommand> item(WidgetTester tester, String id) =>
      tester.widget<PopupMenuItem<EditorCommand>>(find.byKey(ValueKey('editorMenu:$id')));

  testWidgets('오른쪽 단추로 메뉴가 뜨고, 못 쓰는 명령은 이유를 보인다', variant: windows, (tester) async {
    await open(tester, 'a.txt', 'one\ntwo\n');
    await rightClick(tester);
    expect(find.text('정의로 이동'), findsOneWidget);
    expect(find.text('F12'), findsOneWidget);
    expect(item(tester, 'rename').enabled, isFalse);
    expect(item(tester, 'format').enabled, isFalse);
    expect(find.text('언어 서버 없음'), findsNWidgets(2)); // 이름 바꾸기·완성
    expect(find.text('Dart·JSON만 가능'), findsOneWidget);
    expect(item(tester, 'copy').enabled, isTrue);
  });

  testWidgets('고른 명령을 누른 줄에 실행한다', variant: windows, (tester) async {
    await open(tester, 'a.dart', 'one\ntwo\n');
    c.activeTab!.controller.selection = const CodeLineSelection.collapsed(index: 1, offset: 0);
    await settle(tester);
    await rightClick(tester);
    expect(c.activeTab!.controller.selection.extentIndex, 0);
    await tester.tap(find.byKey(const ValueKey('editorMenu:comment')));
    await settle(tester);
    expect(c.activeTab!.controller.text, '// one\ntwo\n');
  });

  testWidgets('고른 글 안에서 누르면 선택이 남는다', variant: windows, (tester) async {
    await open(tester, 'a.txt', 'one\ntwo\n');
    const all = CodeLineSelection(baseIndex: 0, baseOffset: 0, extentIndex: 1, extentOffset: 3);
    c.activeTab!.controller.selection = all;
    await settle(tester);
    await rightClick(tester);
    expect(c.activeTab!.controller.selection, all);
  });
}

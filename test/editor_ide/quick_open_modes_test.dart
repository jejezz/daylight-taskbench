// 빠른 열기의 쪽 바꾸기 (PLAN.md 단계 20): `@` 지금 파일의 심볼, `#` 프로젝트 심볼, `:` 줄.

import 'dart:io';

import 'package:daylight_taskbench/editor/symbol_index.dart';
import 'package:daylight_taskbench/editor/symbols.dart';
import 'package:daylight_taskbench/explorer/quick_open.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  QuickOpenPick? picked;
  var projectLoads = 0;

  Future<void> open(WidgetTester tester, {String initial = ''}) async {
    picked = null;
    projectLoads = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => picked = await showQuickOpenAt(
            context,
            root: '/r',
            files: Future.value(['lib/main.dart', 'lib/user.dart']),
            currentPath: '/r/lib/main.dart',
            currentSymbols: () => const [
              CodeSymbol(name: 'App', kind: SymbolKind.type, line: 3, column: 7),
              CodeSymbol(name: 'build', kind: SymbolKind.method, line: 5, column: 10, container: 'App'),
            ],
            projectSymbols: () async {
              projectLoads++;
              return const [
                IndexedSymbol('lib/user.dart', CodeSymbol(name: 'UserRepository', kind: SymbolKind.type, line: 2, column: 7)),
                IndexedSymbol('lib/user.dart', CodeSymbol(name: 'User', kind: SymbolKind.type, line: 9, column: 7)),
              ];
            },
            initial: initial,
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('@ 로 열면 이 파일의 심볼, 고르면 그 줄·칸', (tester) async {
    await open(tester, initial: '@');
    expect(find.text('App'), findsOneWidget);
    expect(find.text('App · :5'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '@bui');
    await tester.pumpAndSettle();
    expect(find.text('App'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect((picked!.path, picked!.line, picked!.column), ('/r/lib/main.dart', 5, 10));
  });

  testWidgets('# 는 프로젝트 심볼 (처음 쓸 때 한 번 읽는다)', (tester) async {
    await open(tester);
    expect(find.text('main.dart'), findsOneWidget); // 파일 쪽
    expect(projectLoads, 0);
    await tester.enterText(find.byType(TextField), '#');
    await tester.pumpAndSettle();
    expect(find.textContaining('맞는 심볼이 없습니다'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '#User');
    await tester.pumpAndSettle();
    expect(projectLoads, 1);
    expect(find.text('User'), findsOneWidget);
    expect(find.text('UserRepository'), findsOneWidget);
    await tester.tap(find.text('UserRepository'));
    await tester.pumpAndSettle();
    final sep = Platform.pathSeparator;
    expect((picked!.path, picked!.line), ('/r${sep}lib${sep}user.dart', 2));
  });

  testWidgets(': 는 줄로 가기', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), ':42:3');
    await tester.pumpAndSettle();
    expect(find.text('42번째 줄로 가기'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect((picked!.path, picked!.line, picked!.column), ('/r/lib/main.dart', 42, 3));
  });
}

// 탐색기의 검색 쪽 화면 (PLAN.md 단계 18): 결과를 누르면 그 줄·칸을 열고, 설정 단추가 다시 찾는다.

import 'package:daylight_taskbench/explorer/project_search.dart';
import 'package:daylight_taskbench/explorer/project_search_controller.dart';
import 'package:daylight_taskbench/explorer/project_search_view.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('결과를 파일별로 보이고 누르면 줄·칸을 연다', (tester) async {
    final requests = <SearchRequest>[];
    final c = ProjectSearchController(
      rootOf: () => '/r',
      debounce: Duration.zero,
      search: (r) async {
        requests.add(r);
        return const SearchResult(
          files: [
            FileMatches(
              path: '/r/lib/a.dart',
              relative: 'lib/a.dart',
              matches: [
                SearchMatch(line: 3, column: 5, length: 3, preview: 'foo bar', previewStart: 4),
              ],
            ),
          ],
        );
      },
    );
    addTearDown(c.dispose);
    final opened = <(String, int, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ProjectSearchView(
            controller: c,
            onOpenAt: (p, l, col) => opened.add((p, l, col)),
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('projectSearchQuery')), 'bar');
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump();
    expect(find.textContaining('a.dart', findRichText: true), findsOneWidget);
    expect(find.text('1개 파일에서 1개'), findsOneWidget);

    await tester.tap(find.textContaining('foo', findRichText: true));
    expect(opened.single, ('/r/lib/a.dart', 3, 5));

    // 대소문자 구분을 켜면 그 설정으로 다시 찾는다.
    await tester.tap(find.text('Aa'));
    await tester.pump();
    expect(requests.last.options.matchCase, isTrue);

    // 파일 머리줄을 누르면 접힌다.
    await tester.tap(find.textContaining('a.dart', findRichText: true));
    await tester.pump();
    expect(find.textContaining('foo', findRichText: true), findsNothing);
  });
}

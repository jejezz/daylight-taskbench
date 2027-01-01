// 패널 너비 조절 (docs/SIDEBAR_LAYOUT.md): 계산(순수 함수) · 저장 · 구분선을 끌어 조절 · 창이 좁아졌을 때.

import 'package:daylight_taskbench/docks/branch/branch_dock.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/settings/app_settings.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/ui/shell/panels/center_area.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_divider.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_widths.dart';
import 'package:daylight_taskbench/ui/shell/taskbench_shell.dart';
import 'package:daylight_taskbench/window/window_mode.dart';
import 'package:daylight_taskbench/workspace/git_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'terminal/helpers/fake_pty.dart';
import 'terminal/helpers/fake_shell_finder.dart';
import 'test_support.dart';

/// 끌기: 터치 한계(처음 20px 는 끌기로 치지 않는다)만큼 더 끌어서 실제로 [dx]만큼 움직인 것으로 만든다.
Future<void> dragBy(WidgetTester tester, Finder finder, double dx) =>
    tester.drag(finder, Offset(dx + (dx < 0 ? -kDragSlopDefault : kDragSlopDefault), 0));

void main() {
  const pad = PanelWidths.pad, handle = PanelWidths.handle, center = PanelWidths.minCenter;
  ColumnWidth explorer(double w) => (column: PanelColumn.explorer, width: w);
  ColumnWidth left(double w) => (column: PanelColumn.left, width: w);
  ColumnWidth right(double w) => (column: PanelColumn.right, width: w);

  group('PanelWidths — 계산 (카드 폭)', () {
    test('원하는 폭을 최소 이상으로 맞추고, 가운데가 최소 폭을 지키게 줄인다', () {
      expect(PanelWidths.fit(area: 1500, right: right(500)), (left: 0.0, right: 484.0));
      expect(PanelWidths.fit(area: 1500, left: left(500)), (left: 484.0, right: 0.0));
      expect(PanelWidths.fit(area: 1500, right: right(100)).right, PanelColumn.right.minCard);
      expect(PanelWidths.fit(area: 800, right: right(700)).right, 800 - pad * 2 - handle - center);
      expect(PanelWidths.fit(area: 1500), (left: 0.0, right: 0.0));
    });

    test('양쪽과 가운데: 기본 폭은 그대로, 모자라면 탐색기(없으면 왼쪽)부터 줄인다', () {
      expect(PanelWidths.fit(area: 1500, left: explorer(260), right: right(440)), (left: 252.0, right: 424.0));
      for (final (l, r, spec) in [
        (explorer(480), right(760), expandedSpec),
        (left(760), explorer(480), expandedSpec),
        (left(760), right(760), expandedWideSpec),
      ]) {
        final area = spec.minimum.width - PanelWidths.sidebar;
        final f = PanelWidths.fit(area: area, left: l, right: r);
        expect(f.left, greaterThanOrEqualTo(l.column.minCard));
        expect(f.right, greaterThanOrEqualTo(r.column.minCard));
        expect(area - pad * 2 - handle * 2 - f.left - f.right, greaterThanOrEqualTo(center));
      }
    });

    test('가운데가 없으면: 하나는 전부, 둘은 정해진 쪽이 제 폭이고 다른 쪽이 나머지', () {
      expect(PanelWidths.fit(area: 440, right: right(600), center: false), (left: 0.0, right: 424.0));
      expect(PanelWidths.fit(area: 440, left: explorer(210), center: false), (left: 424.0, right: 0.0));
      expect(PanelWidths.fit(area: 708, left: explorer(260), right: right(440), center: false), (left: 252.0, right: 432.0));
      expect(PanelWidths.fit(area: 708, left: left(440), right: explorer(260), center: false), (left: 432.0, right: 252.0));
      expect(PanelWidths.fit(area: 1000, left: left(440), right: right(440), center: false), (left: 424.0, right: 552.0));
      for (final (l, r, spec) in [(explorer(480), right(440), pairSpec), (left(760), right(440), pairWideSpec)]) {
        final f = PanelWidths.fit(area: spec.minimum.width - PanelWidths.sidebar, left: l, right: r, center: false);
        expect(f.left, greaterThanOrEqualTo(l.column.minCard));
        expect(f.right, greaterThanOrEqualTo(r.column.minCard));
      }
    });

    test('창이 넓어지는 중이라 자리가 모자라도 넘치지 않는다', () {
      for (final area in [0.0, 5.0, 17.0, 200.0, 380.0, 440.0, 560.0]) {
        for (final mid in [true, false]) {
          for (final (l, r) in [(explorer(260), right(440)), (left(440), explorer(260)), (left(440), right(440)), (null, right(440)), (left(440), null)]) {
            final f = PanelWidths.fit(area: area, left: l, right: r, center: mid);
            expect([f.left >= 0, f.right >= 0, f.left + f.right <= (area - pad * 2).clamp(0, 9999)], [true, true, true], reason: '$area $mid $l $r $f');
          }
        }
      }
    });
  });

  group('PanelWidths — 저장', () {
    test('탐색기 폭도 범위 안으로 맞춰 따로 저장한다', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await PanelWidths(prefs).set(PanelColumn.explorer, 300);
      expect([PanelWidths(prefs).of(PanelColumn.explorer), PanelWidths(prefs).of(PanelColumn.right)], [300, PanelColumn.right.normal]);
      await PanelWidths(prefs).set(PanelColumn.explorer, 9999);
      expect(PanelWidths(prefs).of(PanelColumn.explorer), PanelColumn.explorer.max);
    });

    test('범위 안으로 맞추고, 바뀔 때만 알리고, 저장했다가 다시 읽는다', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final w = PanelWidths(prefs);
      expect(w.of(PanelColumn.right), PanelColumn.right.normal);
      var n = 0;
      w.addListener(() => n++);
      await w.set(PanelColumn.right, PanelColumn.right.normal); // 같은 값
      expect(n, 0);
      await w.set(PanelColumn.right, 9999);
      expect(w.of(PanelColumn.right), PanelColumn.right.max);
      await w.set(PanelColumn.right, 1);
      expect(w.of(PanelColumn.right), PanelColumn.right.min);
      expect(n, 2);
      final again = PanelWidths(prefs);
      expect(again.of(PanelColumn.right), PanelColumn.right.min);
      await w.reset(PanelColumn.right);
      expect(w.of(PanelColumn.right), PanelColumn.right.normal);
    });

    test('이상한 저장값은 기본값으로 읽는다', () async {
      SharedPreferences.setMockInitialValues({
        'panel_width_dock': double.nan,
      });
      expect(PanelWidths(await SharedPreferences.getInstance()).of(PanelColumn.right), PanelColumn.right.normal);
      SharedPreferences.setMockInitialValues({'panel_width_dock': 5.0});
      final w = PanelWidths(await SharedPreferences.getInstance());
      expect(w.of(PanelColumn.right), PanelColumn.right.min); // 범위 밖은 가까운 값으로
    });
  });

  group('셸 안에서 끌어 조절', () {
    late PanelWidths widths;
    late PanelLayout panels;

    Future<void> pump(WidgetTester tester, {Size size = const Size(1400, 820)}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      widths = PanelWidths(prefs);
      panels = PanelLayout(prefs);
      final settings = await AppSettings.load();
      final ws = await makeWorkspace();
      ws.attachForTest(
        FakeGitStateSource(const GitState(root: '/r', branch: 'main', sha: 'a1')),
        selectedDir: '/r',
      );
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
                docks: [BranchDock()],
                onAbout: () {},
                panels: panels,
                panelWidths: widths,
                terminals: fakeTerminals(FakePtyFactory()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// 패널 열의 폭 = 구분선 왼쪽부터 창 오른쪽 끝까지 (사이드바는 왼쪽).
    double column(WidgetTester tester) => tester.view.physicalSize.width - tester.getRect(find.byType(PanelDivider)).left;

    testWidgets('구분선을 왼쪽으로 끌면 패널이 넓어지고 오른쪽으로 끌면 좁아진다. 값은 저장된다', (tester) async {
      await pump(tester);
      panels.show(PanelId.editor);
      await tester.pumpAndSettle();
      expect(column(tester), PanelColumn.right.normal);
      await dragBy(tester, find.byType(PanelDivider), -100);
      await tester.pumpAndSettle();
      expect(widths.of(PanelColumn.right), PanelColumn.right.normal + 100);
      expect(column(tester), PanelColumn.right.normal + 100);
      await dragBy(tester, find.byType(PanelDivider), 60);
      await tester.pumpAndSettle();
      expect(widths.of(PanelColumn.right), PanelColumn.right.normal + 40);
    });

    testWidgets('끌어도 최소 폭 밑으로 줄지 않고, 두 번 누르면 기본 너비로 돌아간다', (tester) async {
      await pump(tester);
      panels.show(PanelId.editor);
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await dragBy(tester, find.byType(PanelDivider), 200);
        await tester.pumpAndSettle();
      }
      expect(widths.of(PanelColumn.right), PanelColumn.right.min);
      await tester.tap(find.byType(PanelDivider));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(find.byType(PanelDivider));
      await tester.pumpAndSettle();
      expect(widths.of(PanelColumn.right), PanelColumn.right.normal);
      expect(tester.takeException(), isNull);
    });

    testWidgets('원하는 폭이 커도 최소 창(760)에서는 가운데 최소 폭을 지키게 줄여서 보인다 (저장값은 그대로)', (tester) async {
      await pump(tester, size: const Size(760, 820));
      panels.show(PanelId.editor);
      await tester.pumpAndSettle();
      await widths.set(PanelColumn.right, PanelColumn.right.max);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(widths.of(PanelColumn.right), PanelColumn.right.max);
      // 카드(minCenter)의 안쪽: 테두리 1px 씩을 뺀다.
      expect(tester.getSize(find.byType(CenterArea)).width, greaterThanOrEqualTo(PanelWidths.minCenter - 2));
      expect(column(tester), greaterThanOrEqualTo(PanelColumn.right.min));
    });

    testWidgets('탐색기의 구분선은 오른쪽으로 끌면 넓어진다. 패널 폭은 그대로다', (tester) async {
      await pump(tester);
      panels
        ..show(PanelId.editor)
        ..show(PanelId.explorer);
      await tester.pumpAndSettle();
      await dragBy(tester, find.byType(PanelDivider).first, 80);
      await tester.pumpAndSettle();
      expect(widths.of(PanelColumn.explorer), PanelColumn.explorer.normal + 80);
      expect(widths.of(PanelColumn.right), PanelColumn.right.normal);
      expect(tester.takeException(), isNull);
    });

    testWidgets('좁은 창에는 구분선이 없다', (tester) async {
      await pump(tester);
      expect(find.byType(PanelDivider), findsNothing);
    });
  });
}

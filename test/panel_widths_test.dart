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
  group('PanelWidths — 계산', () {
    test('원하는 폭을 최소 이상으로 맞추고, 가운데가 최소 폭을 지키게 줄인다', () {
      expect(PanelWidths.fit(area: 1500, dock: 500), (dock: 500.0, explorer: 0.0));
      expect(PanelWidths.fit(area: 1500, dock: 100).dock, PanelWidths.minDock);
      expect(PanelWidths.fit(area: 800, dock: 700).dock, 800 - PanelWidths.minCenter - PanelWidths.pad);
    });

    test('탐색기까지 있으면 탐색기, 패널 순서로 줄인다', () {
      expect(PanelWidths.fit(area: 1500, dock: 500, explorer: 300), (dock: 500.0, explorer: 300.0));
      final least = expandedSpec.minimum.width - PanelWidths.sidebar;
      final f = PanelWidths.fit(area: least, dock: 760, explorer: 480);
      expect(f.explorer, greaterThanOrEqualTo(PanelWidths.minExplorer));
      expect(f.dock, greaterThanOrEqualTo(PanelWidths.minDock));
      expect(least - f.dock - f.explorer - PanelWidths.pad, greaterThanOrEqualTo(PanelWidths.minCenter));
    });

    test('창이 넓어지는 중이라 자리가 모자라면 패널을 우선하되 넘치지 않는다', () {
      for (final area in [0.0, 5.0, 300.0, 380.0, 440.0, 560.0]) {
        final f = PanelWidths.fit(area: area, dock: 440, explorer: 260);
        expect(f.dock + f.explorer, lessThanOrEqualTo(area < PanelWidths.pad ? 0 : area - PanelWidths.pad));
      }
      expect(PanelWidths.fit(area: 440, dock: 440, explorer: 260).dock, PanelWidths.minDock);
    });
  });

  test('PanelWidths — 에디터가 없거나 한쪽이 비었을 때', () {
    const pad = PanelWidths.pad, handle = PanelWidths.handle;
    // 한쪽만: 남는 폭을 다 쓴다.
    expect(PanelWidths.fit(area: 440, dock: 600, center: false), (dock: 440.0, explorer: 0.0));
    expect(PanelWidths.fit(area: 440, explorer: 200, center: false), (dock: 0.0, explorer: 440 - pad));
    // 양쪽: 탐색기는 원하는 폭, 패널이 나머지. 창 최소 폭에서도 둘 다 최소를 지킨다.
    final both = PanelWidths.fit(area: 708, dock: 440, explorer: 260, center: false);
    expect(both, (dock: 448.0, explorer: 260.0));
    final least = PanelWidths.fit(area: pairSpec.minimum.width - PanelWidths.sidebar, dock: 440, explorer: 480, center: false);
    expect(least.dock, greaterThanOrEqualTo(PanelWidths.minDock));
    expect(least.explorer, greaterThanOrEqualTo(PanelWidths.minExplorer));
    // 창이 넓어지는 중에도 넘치지 않는다.
    for (final area in [0.0, 5.0, 200.0, 380.0, 440.0]) {
      final f = PanelWidths.fit(area: area, dock: 440, explorer: 260, center: false);
      expect(f.dock + f.explorer - handle, lessThanOrEqualTo(area < pad ? 0 : area - pad), reason: '$area');
      expect(f.explorer, greaterThanOrEqualTo(0));
    }
    // 에디터와 한쪽만.
    expect(PanelWidths.fit(area: 1000, explorer: 260), (dock: 0.0, explorer: 260.0));
    expect(PanelWidths.fit(area: 1000), (dock: 0.0, explorer: 0.0));
  });

  group('PanelWidths — 저장', () {
    test('탐색기 폭도 범위 안으로 맞춰 따로 저장한다', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await PanelWidths(prefs).setExplorer(300);
      expect([PanelWidths(prefs).explorer, PanelWidths(prefs).dock], [300, PanelWidths.defaultDock]);
      await PanelWidths(prefs).setExplorer(9999);
      expect(PanelWidths(prefs).explorer, PanelWidths.maxExplorer);
    });

    test('범위 안으로 맞추고, 바뀔 때만 알리고, 저장했다가 다시 읽는다', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final w = PanelWidths(prefs);
      expect(w.dock, PanelWidths.defaultDock);
      var n = 0;
      w.addListener(() => n++);
      await w.setDock(PanelWidths.defaultDock); // 같은 값
      expect(n, 0);
      await w.setDock(9999);
      expect(w.dock, PanelWidths.maxDock);
      await w.setDock(1);
      expect(w.dock, PanelWidths.minDock);
      expect(n, 2);
      final again = PanelWidths(prefs);
      expect(again.dock, PanelWidths.minDock);
      await w.resetDock();
      expect(w.dock, PanelWidths.defaultDock);
    });

    test('이상한 저장값은 기본값으로 읽는다', () async {
      SharedPreferences.setMockInitialValues({
        'panel_width_dock': double.nan,
      });
      expect(PanelWidths(await SharedPreferences.getInstance()).dock, PanelWidths.defaultDock);
      SharedPreferences.setMockInitialValues({'panel_width_dock': 5.0});
      final w = PanelWidths(await SharedPreferences.getInstance());
      expect(w.dock, PanelWidths.minDock); // 범위 밖은 가까운 값으로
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
      expect(column(tester), PanelWidths.defaultDock);
      await dragBy(tester, find.byType(PanelDivider), -100);
      await tester.pumpAndSettle();
      expect(widths.dock, PanelWidths.defaultDock + 100);
      expect(column(tester), PanelWidths.defaultDock + 100);
      await dragBy(tester, find.byType(PanelDivider), 60);
      await tester.pumpAndSettle();
      expect(widths.dock, PanelWidths.defaultDock + 40);
    });

    testWidgets('끌어도 최소 폭 밑으로 줄지 않고, 두 번 누르면 기본 너비로 돌아간다', (tester) async {
      await pump(tester);
      panels.show(PanelId.editor);
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await dragBy(tester, find.byType(PanelDivider), 200);
        await tester.pumpAndSettle();
      }
      expect(widths.dock, PanelWidths.minDock);
      await tester.tap(find.byType(PanelDivider));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(find.byType(PanelDivider));
      await tester.pumpAndSettle();
      expect(widths.dock, PanelWidths.defaultDock);
      expect(tester.takeException(), isNull);
    });

    testWidgets('원하는 폭이 커도 최소 창(760)에서는 가운데 최소 폭을 지키게 줄여서 보인다 (저장값은 그대로)', (tester) async {
      await pump(tester, size: const Size(760, 820));
      panels.show(PanelId.editor);
      await tester.pumpAndSettle();
      await widths.setDock(PanelWidths.maxDock);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(widths.dock, PanelWidths.maxDock);
      // 카드(minCenter)의 안쪽: 테두리 1px 씩을 뺀다.
      expect(tester.getSize(find.byType(CenterArea)).width, greaterThanOrEqualTo(PanelWidths.minCenter - 2));
      expect(column(tester), greaterThanOrEqualTo(PanelWidths.minDock));
    });

    testWidgets('탐색기의 구분선은 오른쪽으로 끌면 넓어진다. 패널 폭은 그대로다', (tester) async {
      await pump(tester);
      panels
        ..show(PanelId.editor)
        ..show(PanelId.explorer);
      await tester.pumpAndSettle();
      await dragBy(tester, find.byType(PanelDivider).first, 80);
      await tester.pumpAndSettle();
      expect(widths.explorer, PanelWidths.defaultExplorer + 80);
      expect(widths.dock, PanelWidths.defaultDock);
      expect(tester.takeException(), isNull);
    });

    testWidgets('좁은 창에는 구분선이 없다', (tester) async {
      await pump(tester);
      expect(find.byType(PanelDivider), findsNothing);
    });
  });
}

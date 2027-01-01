// 모드별 창 크기 계산 (PLAN.md §1.13). 화면에 아무것도 하지 않는 순수 함수만 본다.

import 'dart:convert';
import 'dart:ui';

import 'package:daylight_taskbench/ui/shell/panels/panel_widths.dart';
import 'package:daylight_taskbench/window/window_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const work = Rect.fromLTWH(0, 25, 1600, 875);

  group('anchored — 사이드바가 있는 가장자리를 고정하고 반대쪽으로 늘어난다', () {
    const wide = Size(1240, 820);

    test('자리가 있으면 왼쪽과 위쪽이 그대로다', () {
      const current = Rect.fromLTWH(100, 50, 488, 820);
      expect(WindowModeMath.anchored(current, wide, work: work), const Rect.fromLTWH(100, 50, 1240, 820));
      expect(WindowModeMath.anchored(current, wide), const Rect.fromLTWH(100, 50, 1240, 820)); // 모니터 정보가 없어도
    });

    test('오른쪽이 화면 밖으로 나가면 화면 안으로 민다', () {
      final r = WindowModeMath.anchored(const Rect.fromLTWH(1112, 50, 488, 820), wide, work: work);
      expect(r, const Rect.fromLTWH(360, 50, 1240, 820));
    });

    test('작업 영역보다 크면 줄인다', () {
      expect(WindowModeMath.anchored(const Rect.fromLTWH(0, 25, 488, 960), const Size(2400, 1200), work: work), work);
    });

    test('사이드바가 오른쪽이면 오른쪽 가장자리를 고정하고 왼쪽으로 늘어난다. 걸리면 안으로 민다', () {
      expect(WindowModeMath.anchored(const Rect.fromLTWH(1112, 50, 488, 820), wide, right: true, work: work), const Rect.fromLTWH(360, 50, 1240, 820));
      expect(WindowModeMath.anchored(const Rect.fromLTWH(360, 50, 1240, 820), const Size(488, 820), right: true, work: work), const Rect.fromLTWH(1112, 50, 488, 820));
      expect(WindowModeMath.anchored(const Rect.fromLTWH(100, 50, 488, 820), wide, right: true, work: work).left, 0);
    });

    test('밀렸던 창은 좁아질 때 밀리기 전 자리로, 그 사이 옮겼으면 옮긴 자리에 남는다', () {
      const pushed = (from: 1112.0, to: 360.0);
      expect(WindowModeMath.returnEdge(360, pushed), 1112);
      expect(WindowModeMath.returnEdge(361, pushed), 1112); // 배율 반올림
      expect(WindowModeMath.returnEdge(200, pushed), 200);
      expect(WindowModeMath.returnEdge(360, null), 360);
    });
  });

  group('sanitize — 저장한 크기가 이상하면 기본으로 돌린다', () {
    test('없거나 최소보다 작으면 기본 크기', () {
      expect(WindowModeMath.sanitize(null, dockSpec), dockSpec.size);
      expect(
        WindowModeMath.sanitize(const Size(200, 200), expandedSpec),
        expandedSpec.size,
      );
      expect(
        WindowModeMath.sanitize(const Size(double.nan, 600), dockSpec),
        dockSpec.size,
      );
    });

    test('정상이면 그대로', () {
      expect(
        WindowModeMath.sanitize(const Size(1000, 700), expandedSpec),
        const Size(1000, 700),
      );
    });
  });

  group('target — 모드가 바뀌어도 높이는 그대로, 너비만 그 모드의 것', () {
    test('저장한 너비가 있으면 그것, 높이는 지금 높이', () {
      final t = WindowModeMath.target(
        savedWidth: 1100,
        currentHeight: 700,
        spec: expandedSpec,
      );
      expect(t, const Size(1100, 700));
    });

    test('저장한 너비가 없거나 이상하면 그 모드의 기본 너비', () {
      expect(
        WindowModeMath.target(
          savedWidth: null,
          currentHeight: 700,
          spec: expandedSpec,
        ).width,
        expandedSpec.size.width,
      );
      expect(
        WindowModeMath.target(
          savedWidth: 100,
          currentHeight: 700,
          spec: expandedSpec,
        ).width,
        expandedSpec.size.width,
      );
      expect(
        WindowModeMath.target(
          savedWidth: double.nan,
          currentHeight: 700,
          spec: dockSpec,
        ).width,
        dockSpec.size.width,
      );
    });

    test('높이는 그 모드의 최소 높이보다 작아지지 않는다', () {
      expect(
        WindowModeMath.target(
          savedWidth: null,
          currentHeight: 300,
          spec: dockSpec,
        ).height,
        dockSpec.minimum.height,
      );
    });

    test('높이가 바뀌지 않는다 (기본 높이로 되돌아가지 않는다)', () {
      final t = WindowModeMath.target(
        savedWidth: null,
        currentHeight: 640,
        spec: expandedSpec,
      );
      expect(t.height, 640);
      expect(t.height, isNot(expandedSpec.size.height));
    });
  });

  test('parseSize', () {
    expect(WindowModeMath.parseSize('440.0,960.0'), const Size(440, 960));
    expect(WindowModeMath.parseSize('abc'), isNull);
    expect(WindowModeMath.parseSize('1,2,3'), isNull);
    expect(WindowModeMath.parseSize(null), isNull);
  });

  test('사이드바와 패널이 들어가는 최소 폭', () {
    expect(dockSpec.minimum.width, PanelWidths.sidebar + PanelWidths.minDock);
    expect(dockSpec.size.width, PanelWidths.sidebar + PanelWidths.defaultDock);
    expect(
      expandedSpec.minimum.width,
      greaterThanOrEqualTo(PanelWidths.sidebar + PanelWidths.minDock + PanelWidths.minCenter + PanelWidths.pad),
    );
  });

  group('사이드바가 없던 판에서 저장한 좁은 창', () {
    test('한 번만 48 넓힌다', () async {
      SharedPreferences.setMockInitialValues({
        'window_size_dock': '440.0,900.0',
        'window_width_dock': 440.0,
        'window_width_expanded': 1300.0,
        'window_placement': '{"x":10,"y":20,"w":880,"h":1800,"scale":2,"max":false}',
      });
      final prefs = await SharedPreferences.getInstance();
      expect(WindowModeController(prefs).initialSize, const Size(488, 900));
      expect(prefs.getDouble('window_width_dock'), 488);
      expect(prefs.getDouble('window_width_expanded'), 1300); // 넓은 창은 그대로
      expect(jsonDecode(prefs.getString('window_placement')!), containsPair('w', 976)); // 물리 픽셀: 48 × 배율 2
      expect(WindowModeController(prefs).initialSize, const Size(488, 900)); // 다음 실행에는 그대로
    });

    test('저장한 것이 없으면 새 기본 크기로 열고, 이상한 값에도 멈추지 않는다', () async {
      SharedPreferences.setMockInitialValues({});
      expect(WindowModeController(await SharedPreferences.getInstance()).initialSize, dockSpec.size);
      SharedPreferences.setMockInitialValues({'window_placement': '{', 'window_size_dock': 'x'});
      expect(WindowModeController(await SharedPreferences.getInstance()).initialSize, dockSpec.size);
    });
  });

  group('도킹 창 위치 기억 (macOS)', () {
    const screens = [Rect.fromLTWH(0, 25, 1600, 875)];
    const size = Size(440, 960);

    test('모니터 안의 위치는 그대로 쓴다', () {
      expect(WindowModeMath.positionVisible(const Offset(1100, 40), size, screens), isTrue);
    });

    test('거의 화면 밖(가로 100 미만만 걸침)이면 쓰지 않는다 — 모니터를 뗐을 때', () {
      expect(WindowModeMath.positionVisible(const Offset(1550, 40), size, screens), isFalse);
      expect(WindowModeMath.positionVisible(const Offset(3000, 40), size, screens), isFalse);
      expect(WindowModeMath.positionVisible(const Offset(100, 880), size, screens), isFalse);
    });

    test('다른 모니터에 걸쳐 있으면 그 모니터 기준으로 본다', () {
      const two = [Rect.fromLTWH(0, 25, 1600, 875), Rect.fromLTWH(1600, 0, 1920, 1080)];
      expect(WindowModeMath.positionVisible(const Offset(2000, 100), size, two), isTrue);
    });

    test('저장한 위치를 읽고, 이상한 값은 무시한다', () async {
      SharedPreferences.setMockInitialValues({WindowModeController.dockPosKey: '120.5,48'});
      var c = WindowModeController(await SharedPreferences.getInstance());
      expect(c.savedPosition, const Offset(120.5, 48));
      SharedPreferences.setMockInitialValues({WindowModeController.dockPosKey: 'x,y'});
      c = WindowModeController(await SharedPreferences.getInstance());
      expect(c.savedPosition, isNull);
      SharedPreferences.setMockInitialValues({});
      c = WindowModeController(await SharedPreferences.getInstance());
      expect(c.savedPosition, isNull);
    });
  });
}

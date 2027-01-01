// 모드별 창 크기 계산 (PLAN.md §1.13). 화면에 아무것도 하지 않는 순수 함수만 본다.

import 'dart:convert';
import 'dart:ui';

import 'package:daylight_taskbench/ui/shell/panels/panel_widths.dart';
import 'package:daylight_taskbench/window/window_mode.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const work = Rect.fromLTWH(0, 25, 1600, 875);

  group('anchored — 한쪽 가장자리를 고정하고 반대쪽으로 늘어난다', () {
    const wide = Size(1240, 820);

    test('자리가 있으면 오른쪽과 위쪽이 그대로다. 좁아질 때도 같다', () {
      const narrow = Rect.fromLTWH(1012, 50, 488, 820);
      const expanded = Rect.fromLTWH(260, 50, 1240, 820);
      expect(WindowModeMath.anchored(narrow, wide, work: work), expanded);
      expect(WindowModeMath.anchored(narrow, wide), expanded); // 모니터 정보가 없어도
      expect(WindowModeMath.anchored(expanded, narrow.size, work: work), narrow);
    });

    test('왼쪽이 화면 밖으로 나가면 화면 안으로 민다', () {
      final r = WindowModeMath.anchored(const Rect.fromLTWH(100, 50, 488, 820), wide, work: work);
      expect(r, const Rect.fromLTWH(0, 50, 1240, 820));
    });

    test('작업 영역보다 크면 줄인다', () {
      expect(WindowModeMath.anchored(const Rect.fromLTWH(0, 25, 488, 960), const Size(2400, 1200), work: work), work);
    });

    test('왼쪽을 고정하면 오른쪽으로 늘어나고, 오른쪽 끝에 걸리면 안으로 민다', () {
      const narrow = Rect.fromLTWH(100, 50, 488, 820);
      expect(WindowModeMath.anchored(narrow, wide, work: work, fixLeft: true), const Rect.fromLTWH(100, 50, 1240, 820));
      expect(WindowModeMath.anchored(narrow.translate(900, 0), wide, work: work, fixLeft: true), const Rect.fromLTWH(360, 50, 1240, 820));
    });

    test('밀렸던 창은 밀리기 전 자리에서 다시 재고, 그 사이 옮겼으면 옮긴 자리에서 잰다', () {
      const now = Rect.fromLTWH(0, 50, 1240, 820);
      const byRight = (left: false, from: 588.0, to: 1240.0);
      expect(WindowModeMath.unpushed(now, byRight).right, 588);
      expect(WindowModeMath.unpushed(now.translate(1, 0), byRight).right, 588); // 배율 반올림
      expect(WindowModeMath.unpushed(now.translate(50, 0), byRight).right, 1290);
      expect(WindowModeMath.unpushed(now, (left: true, from: 300.0, to: 0.0)).left, 300);
      expect(WindowModeMath.unpushed(now, null), now);
    });
  });

  group('모드를 바꾸면 실제로 옮기는 자리 (창 대신 가짜 채널)', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    late Rect window;
    late WindowModeController c;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      c = WindowModeController(await SharedPreferences.getInstance());
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(const MethodChannel('window_manager'), (call) async {
        final a = (call.arguments as Map?) ?? const {};
        switch (call.method) {
          case 'getBounds':
            return {'x': window.left, 'y': window.top, 'width': window.width, 'height': window.height};
          case 'setBounds':
            window = Rect.fromLTWH(a['x'] as double, a['y'] as double, a['width'] as double, a['height'] as double);
          case 'isMaximized' || 'isFullScreen' || 'isMinimized':
            return false;
        }
        return null;
      });
      messenger.setMockMethodCallHandler(const MethodChannel('dev.leanflutter.plugins/screen_retriever'), (call) async => {
        'displays': [
          {
            'id': '1',
            'size': {'width': 1600.0, 'height': 900.0},
            'visiblePosition': {'dx': 0.0, 'dy': 25.0},
            'visibleSize': {'width': 1600.0, 'height': 875.0},
          },
        ],
      });
    });

    test('오른쪽으로 넓어졌다가 처음 자리로 돌아온다', () async {
      const home = Rect.fromLTWH(100, 50, 488, 820);
      window = home;
      await c.switchTo(WindowMode.expanded, fixLeft: true);
      expect(window, const Rect.fromLTWH(100, 50, 1240, 820));
      await c.switchTo(WindowMode.dock, fixLeft: true);
      expect(window, home);
    });

    test('오른쪽 끝에 걸려 밀려도 단계를 거쳐 처음 자리로 돌아온다', () async {
      const home = Rect.fromLTWH(1100, 50, 488, 820);
      window = home;
      await c.switchTo(WindowMode.pair, fixLeft: true);
      expect(window.right, 1600);
      await c.switchTo(WindowMode.expanded, fixLeft: true);
      expect([window.left, window.right], [360, 1600]);
      await c.switchTo(WindowMode.dock, fixLeft: true);
      expect(window, home);
    });

    test('넓힐 때와 줄일 때 고정한 쪽이 달라도 화면 안이고, 남은 패널이 제자리다', () async {
      window = const Rect.fromLTWH(1100, 50, 488, 820);
      await c.switchTo(WindowMode.pair, fixLeft: true); // 왼쪽 패널 옆에 오른쪽 패널
      final right = window.right;
      await c.switchTo(WindowMode.dock); // 왼쪽 패널을 껐다
      expect([window.right, window.width], [right, 488]);
      await c.switchTo(WindowMode.pair); // 다시 켠다
      expect([window.right, window.width], [right, 756]);
      await c.switchTo(WindowMode.dock, fixLeft: true); // 오른쪽 패널을 껐다: 처음 모습
      expect(window.left, 1100);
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
    expect(dockSpec.minimum.width, PanelWidths.sidebar + PanelColumn.right.min);
    expect(dockSpec.size.width, PanelWidths.sidebar + PanelColumn.right.normal);
    expect(
      expandedSpec.minimum.width,
      greaterThanOrEqualTo(PanelWidths.sidebar + PanelColumn.right.min + PanelWidths.minCenter + PanelColumn.explorer.min + PanelWidths.pad),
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

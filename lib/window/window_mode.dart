// 좁은 창(도킹)과 넓은 창의 크기 (docs/SIDEBAR_LAYOUT.md §3). 모드는 패널을 켠 자리에서 파생되고(PanelLayout),
// 이 클래스는 모드가 바뀔 때 창 크기를 그 모드의 크기로 바꾸고 모드별로 기억한다.
//
// - 모드가 바뀌면 **너비만** 그 모드의 것으로 바꾼다. 높이는 사용자가 맞춰 둔 그대로 둔다 (패널을 켰다고
//   창 높이가 바뀌면 안 된다). 너비는 모드별로 기억한다.
// - **그대로 남는 패널 쪽 가장자리를 고정한 채** 반대쪽으로 늘어나거나 줄어든다 (어느 쪽인지는 `fixesLeftEdge`).
//   창이 화면 밖으로 나가지 않게 모니터 작업 영역 안으로 맞추고, 그래서 밀렸으면 다시 좁아질 때 밀리기 전 자리로 돌아간다.
// - 앱은 항상 도킹 모드로 시작한다 (패널 켜짐은 저장하지 않는다). Windows 는 기존 [WindowPlacement]가 도킹
//   모드의 위치·크기를 기억한다 (다른 모드에서는 저장하지 않아 다음 시작이 큰 창으로 열리지 않는다).

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'window_placement.dart';

/// 창 크기 모드. 패널이 한쪽에만 있으면 [dock], 양쪽에 있으면 [pair], 에디터나 터미널을 켜면 [expanded]다.
/// 양쪽이 모두 넓은 패널(탐색기가 아닌 것)이면 `Wide`가 붙은 것이다.
enum WindowMode { dock, pair, pairWide, expanded, expandedWide }

class WindowModeSpec {
  const WindowModeSpec({
    required this.size,
    required this.minimum,
    required this.widthKey,
  });

  final Size size;
  final Size minimum;

  /// 이 모드의 마지막 너비를 저장하는 키.
  final String widthKey;
}

/// 사이드바가 생기며 좁은 창이 넓어진 만큼. 패널 폭은 전과 같다.
const sidebarExtra = 48.0;

/// 좁은 창: 편집기 옆 세로 창 = 사이드바 48 + 패널 440 (최소 380).
const dockSpec = WindowModeSpec(
  size: Size(488, 960),
  minimum: Size(428, 560),
  widthKey: 'window_width_dock',
);

/// 양쪽에 패널: 사이드바 48 + 탐색기 260 (최소 204) + 패널 440 (최소 380) + 여백 8.
const pairSpec = WindowModeSpec(
  size: Size(756, 960),
  minimum: Size(640, 560),
  widthKey: 'window_width_pair',
);

/// 양쪽에 넓은 패널: 사이드바 48 + 패널 440 (최소 380) 둘.
const pairWideSpec = WindowModeSpec(
  size: Size(928, 960),
  minimum: Size(808, 560),
  widthKey: 'window_width_pair_wide',
);

/// 가운데: 최소 910 = 사이드바 48 + 패널 최소 380 + 가운데 최소 270 + 탐색기 최소 204 + 여백 8.
const expandedSpec = WindowModeSpec(
  size: Size(1240, 820),
  minimum: Size(910, 560),
  widthKey: 'window_width_expanded',
);

/// 양쪽에 넓은 패널과 가운데. 최소 1086 = 사이드바 48 + 패널 최소 380 둘 + 가운데 최소 270 + 여백 8.
const expandedWideSpec = WindowModeSpec(
  size: Size(1440, 820),
  minimum: Size(1086, 560),
  widthKey: 'window_width_expanded_wide',
);

WindowModeSpec specOf(WindowMode mode) => switch (mode) {
  WindowMode.dock => dockSpec,
  WindowMode.pair => pairSpec,
  WindowMode.pairWide => pairWideSpec,
  WindowMode.expanded => expandedSpec,
  WindowMode.expandedWide => expandedWideSpec,
};

/// 창이 화면 끝에 걸려 밀린 일: 고정하려던 가장자리(왼쪽인지)와 그 x의 밀리기 전과 뒤.
typedef PushedEdge = ({bool left, double from, double to});

/// 크기 계산 (화면에 아무것도 하지 않는 순수 함수라서 테스트할 수 있다).
abstract final class WindowModeMath {
  /// [current] 창을 [target] 크기로 바꾼다. 위쪽과, [fixLeft]면 왼쪽, 아니면 오른쪽 가장자리를 고정한다.
  /// [work]가 있으면 그 작업 영역 안에 들어오도록 줄이고 밀어 넣는다.
  static Rect anchored(Rect current, Size target, {Rect? work, bool fixLeft = false}) {
    final rect = Offset(fixLeft ? current.left : current.right - target.width, current.top) & target;
    return work == null ? rect : fitInto(rect, work);
  }

  /// [rect]를 작업 영역 [work] 안에 완전히 들어오게 줄이고 민다.
  static Rect fitInto(Rect rect, Rect work) {
    final w = rect.width.clamp(0.0, work.width);
    final h = rect.height.clamp(0.0, work.height);
    return Rect.fromLTWH(
      rect.left.clamp(work.left, math.max(work.left, work.right - w)),
      rect.top.clamp(work.top, math.max(work.top, work.bottom - h)),
      w,
      h,
    );
  }

  /// 모드를 바꾸기 전에 볼 창의 자리. 전에 화면 끝에 걸려 밀렸고([pushed]) 그 뒤 창이 그대로면 밀리기 전 자리,
  /// 사용자가 옮겼으면(또는 밀리지 않았으면) 지금 자리 [current].
  static Rect unpushed(Rect current, PushedEdge? pushed) {
    if (pushed == null) return current;
    final edge = pushed.left ? current.left : current.right;
    return (edge - pushed.to).abs() <= 2 ? current.translate(pushed.from - edge, 0) : current;
  }

  /// 모드가 바뀔 때의 목표 크기: 너비는 그 모드의 기억(없으면 기본), 높이는 지금 높이 그대로.
  /// 둘 다 그 모드의 최소 크기보다 작아지지 않는다.
  static Size target({
    required double? savedWidth,
    required double currentHeight,
    required WindowModeSpec spec,
  }) {
    final width = sanitizeWidth(savedWidth, spec);
    final height = currentHeight.isFinite && currentHeight > spec.minimum.height
        ? currentHeight
        : spec.minimum.height;
    return Size(width, height);
  }

  /// 저장한 너비가 없거나 최소 너비보다 작거나 이상하면 그 모드의 기본 너비로 돌린다.
  static double sanitizeWidth(double? saved, WindowModeSpec spec) {
    if (saved == null || !saved.isFinite || saved < spec.minimum.width) {
      return spec.size.width;
    }
    return saved;
  }

  /// 창의 왼쪽 위가 [pos] 일 때, 제목 표시줄을 잡을 수 있을 만큼(가로 100·세로 50) 어느 모니터 작업 영역 [areas]
  /// 에 걸쳐 있는가.
  static bool positionVisible(Offset pos, Size size, List<Rect> areas) {
    final window = pos & size;
    for (final a in areas) {
      final i = window.intersect(a);
      if (i.width >= 100 && i.height >= 50) return true;
    }
    return false;
  }

  /// 저장한 크기가 최소 크기보다 작거나 이상하면 기본 크기로 돌린다.
  static Size sanitize(Size? saved, WindowModeSpec spec) {
    if (saved == null ||
        !saved.width.isFinite ||
        !saved.height.isFinite ||
        saved.width < spec.minimum.width ||
        saved.height < spec.minimum.height) {
      return spec.size;
    }
    return saved;
  }

  static Size? parseSize(String? raw) {
    if (raw == null) return null;
    final parts = raw.split(',');
    if (parts.length != 2) return null;
    final w = double.tryParse(parts[0]);
    final h = double.tryParse(parts[1]);
    if (w == null || h == null) return null;
    return Size(w, h);
  }
}

class WindowModeController with WindowListener {
  WindowModeController(this._prefs) {
    _widened = _widenOnce();
    if (WindowPlacement.enabled) {
      _placement = WindowPlacement(
        _prefs,
        defaultSize: dockSpec.size,
        // 도킹 모드가 아닐 때는 위치·크기를 저장하지 않는다 — 다음 시작은 항상 도킹이다.
        isDocked: () => _mode != WindowMode.dock,
      );
    }
  }

  /// 도킹 모드의 크기를 저장하는 키 (Windows 가 아닌 곳).
  static const dockSizeKey = 'window_size_dock';

  /// 도킹 모드의 창 위치(왼쪽 위, 논리 좌표)를 저장하는 키 (Windows 가 아닌 곳 — Windows 는 [WindowPlacement]).
  static const dockPosKey = 'window_pos_dock';

  /// 사이드바만큼 넓힌 것을 적어 두는 키.
  static const sidebarKey = 'window_sidebar';

  final SharedPreferences _prefs;
  WindowPlacement? _placement;

  /// 이번 실행에서 저장된 좁은 창을 넓혔다.
  late final bool _widened;

  PushedEdge? _pushed;
  WindowMode _mode = WindowMode.dock;
  Timer? _debounce;

  WindowMode get mode => _mode;
  WindowModeSpec get spec => specOf(_mode);

  /// 사이드바가 없던 판에서 저장한 좁은 창을 **한 번만** 그만큼 넓힌다 — 안 그러면 패널이 좁아진다.
  bool _widenOnce() {
    if (_prefs.getBool(sidebarKey) ?? false) return false;
    _prefs.setBool(sidebarKey, true);
    // 크기를 저장한 적이 없어도(기본 크기만 썼어도) 기억한 위치에서 창이 넓어진다.
    var changed = _prefs.containsKey(dockPosKey);
    final width = _prefs.getDouble(dockSpec.widthKey);
    if (width != null && width.isFinite) {
      _prefs.setDouble(dockSpec.widthKey, width + sidebarExtra);
      changed = true;
    }
    final size = WindowModeMath.parseSize(_prefs.getString(dockSizeKey));
    if (size != null) {
      _prefs.setString(dockSizeKey, '${size.width + sidebarExtra},${size.height}');
      changed = true;
    }
    // Windows 의 배치 (물리 픽셀). 화면 밖으로 넘치는 것은 복원할 때 안으로 민다.
    final raw = _prefs.getString(WindowPlacement.defaultKey);
    if (raw != null) {
      try {
        final json = jsonDecode(raw);
        final saved = SavedPlacement.fromJson(json);
        if (saved != null) {
          final b = saved.bounds;
          final wider = SavedPlacement(
            bounds: Rect.fromLTWH(b.left, b.top, b.width + sidebarExtra * saved.scale, b.height),
            scale: saved.scale,
            maximized: saved.maximized,
          );
          _prefs.setString(WindowPlacement.defaultKey, jsonEncode(wider.toJson()));
        }
      } on FormatException {
        // 읽을 수 없는 값은 배치 도우미가 버린다.
      }
    }
    return changed;
  }

  /// 시작할 때 쓸 창 크기: 도킹 모드에서 기억한 크기가 있으면 그것, 없으면 기본.
  Size get initialSize => WindowModeMath.sanitize(
    WindowModeMath.parseSize(_prefs.getString(dockSizeKey)),
    dockSpec,
  );

  /// 마지막으로 기억한 도킹 창 위치. 없거나 이상하면 null.
  Offset? get savedPosition {
    final raw = _prefs.getString(dockPosKey);
    if (raw == null) return null;
    final parts = raw.split(',');
    if (parts.length != 2) return null;
    final x = double.tryParse(parts[0]);
    final y = double.tryParse(parts[1]);
    if (x == null || y == null || !x.isFinite || !y.isFinite) return null;
    return Offset(x, y);
  }

  /// 기억한 위치로 창을 옮긴다. 기억한 위치가 없거나 지금은 어느 모니터에도 (제목 표시줄을 잡을 만큼) 걸치지
  /// 않으면(모니터를 뗐을 때) false — 부르는 쪽이 가운데에 둔다. Windows 는 [WindowPlacement]가 하므로 false.
  Future<bool> restorePosition(Size windowSize) async {
    final pos = savedPosition;
    if (pos == null || _placement != null) return false;
    try {
      final displays = await screenRetriever.getAllDisplays();
      final areas = [
        for (final d in displays)
          (d.visiblePosition ?? Offset.zero) & (d.visibleSize ?? d.size),
      ];
      if (!WindowModeMath.positionVisible(pos, windowSize, areas)) return false;
      // 방금 넓힌 창이 화면 오른쪽 끝에 붙어 있었으면 넓힌 만큼 밖으로 나간다 — 이번만 안으로 민다.
      final work = _widened ? _mostCovered(pos & windowSize, areas) : null;
      await windowManager.setPosition(
        work == null ? pos : WindowModeMath.fitInto(pos & windowSize, work).topLeft,
      );
      return true;
    } catch (e) {
      debugPrint('window position restore failed: $e');
      return false;
    }
  }

  /// Windows 의 배치 도우미 (그 밖 OS 는 null).
  WindowPlacement? get placement => _placement;

  /// 창을 보인 뒤에 한 번 부른다.
  void attach() {
    _placement?.attach();
    windowManager.addListener(this);
  }

  void detach() {
    _debounce?.cancel();
    _placement?.detach();
    windowManager.removeListener(this);
  }

  // ── 크기·위치 기억 ───────────────────────────────────────────────────────

  @override
  void onWindowMoved() {
    // 위치는 도킹 모드에서만 기억한다 (넓은 창은 화면 끝에 걸려 밀릴 수 있어서, 다음 시작이 어긋난다).
    if (_mode != WindowMode.dock || _placement != null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _savePosition);
  }

  Future<void> _savePosition() async {
    try {
      if (await windowManager.isMaximized() ||
          await windowManager.isFullScreen() ||
          await windowManager.isMinimized()) {
        return;
      }
      final pos = await windowManager.getPosition();
      await _prefs.setString(dockPosKey, '${pos.dx},${pos.dy}');
    } catch (e) {
      debugPrint('window position save failed: $e');
    }
  }

  @override
  void onWindowResized() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _saveSize);
  }

  /// 지금 모드의 너비를 저장한다. 도킹 모드는 (Windows 가 아니면) 크기도 저장한다.
  Future<void> _saveSize() async {
    try {
      if (await windowManager.isMaximized() ||
          await windowManager.isFullScreen() ||
          await windowManager.isMinimized()) {
        return;
      }
      final size = await windowManager.getSize();
      await _prefs.setDouble(spec.widthKey, size.width);
      if (_mode == WindowMode.dock && _placement == null) {
        await _prefs.setString(dockSizeKey, '${size.width},${size.height}');
      }
    } catch (e) {
      debugPrint('window size save failed: $e');
    }
  }

  // ── 모드 전환 ────────────────────────────────────────────────────────────

  /// 모드가 바뀌었을 때 창의 **너비만** 그 모드의 것으로 바꾼다 (높이는 그대로). 같은 모드면 아무것도 하지 않는다.
  /// [fixLeft]면 왼쪽 가장자리를, 아니면 오른쪽 가장자리를 그대로 둔다.
  /// 잇따라 부르면 차례로 한다 — 겹치면 앞의 것이 나중에 끝나 엉뚱한 크기로 남는다.
  Future<void> switchTo(WindowMode next, {bool fixLeft = false}) =>
      _switching = _switching.then((_) => _switch(next, fixLeft));

  Future<void> _switching = Future.value();

  Future<void> _switch(WindowMode next, bool fixLeft) async {
    if (next == _mode) return;
    final prev = _mode;
    final fromSpec = specOf(prev);
    final toSpec = specOf(next);
    try {
      await _saveSize(); // 떠나는 모드의 너비를 기억한다
      _mode = next;
      // 줄일 때는 최소 크기를 먼저 낮추고, 늘릴 때는 늘린 뒤에 올린다 (창이 최소 크기에 걸려 안 줄어드는 것을 막는다).
      await windowManager.setMinimumSize(
        Size(
          fromSpec.minimum.width < toSpec.minimum.width
              ? fromSpec.minimum.width
              : toSpec.minimum.width,
          fromSpec.minimum.height < toSpec.minimum.height
              ? fromSpec.minimum.height
              : toSpec.minimum.height,
        ),
      );
      final current = await windowManager.getBounds();
      final target = WindowModeMath.target(
        savedWidth: _prefs.getDouble(toSpec.widthKey),
        currentHeight: current.height,
        spec: toSpec,
      );
      // 밀리기 전 자리에서 다시 잰다 — 좁은 창 → 중간 → 넓은 창 → 좁은 창으로 돌아와도 처음 자리다.
      final start = WindowModeMath.unpushed(current, _pushed);
      final bounds = WindowModeMath.anchored(start, target, work: await _workAreaOf(current), fixLeft: fixLeft);
      final (from, to) = fixLeft ? (start.left, bounds.left) : (start.right, bounds.right);
      _pushed = to != from ? (left: fixLeft, from: from, to: to) : null;
      await windowManager.setBounds(bounds);
      await windowManager.setMinimumSize(toSpec.minimum);
    } catch (e) {
      // 크기를 못 바꿔도 앱은 계속 쓸 수 있어야 한다.
      _mode = next;
      debugPrint('window mode switch failed: $e');
    }
  }

  /// 창이 걸쳐 있는 모니터의 작업 영역 (논리 좌표). 못 찾으면 null.
  Future<Rect?> _workAreaOf(Rect window) async {
    try {
      final displays = await screenRetriever.getAllDisplays();
      return _mostCovered(window, [
        for (final d in displays) (d.visiblePosition ?? Offset.zero) & (d.visibleSize ?? d.size),
      ]);
    } catch (_) {
      return null;
    }
  }

  /// [areas] 가운데 [window]와 가장 많이 겹치는 것. 겹치는 곳이 없으면 null.
  static Rect? _mostCovered(Rect window, List<Rect> areas) {
    Rect? best;
    var bestArea = 0.0;
    for (final area in areas) {
      final i = window.intersect(area);
      final a = i.width <= 0 || i.height <= 0 ? 0.0 : i.width * i.height;
      if (a > bestArea) {
        best = area;
        bestArea = a;
      }
    }
    return best;
  }
}

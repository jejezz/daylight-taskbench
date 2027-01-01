// 넓은 창의 너비 나누기 (docs/SIDEBAR_LAYOUT.md): 사이드바 · 패널 · 가운데(에디터|터미널). 패널은 구분선을 끌어 너비를
// 바꾸고, 가운데는 남는 폭을 쓴다. 원하는 너비는 저장하고(다음 실행에도), 창이 좁아지면 그 순간만 최소 너비를 지키는
// 선에서 줄여서 보인다(저장한 값은 그대로 둔다).
// 계산은 화면과 무관한 순수 함수라서 테스트할 수 있다.

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PanelWidths extends ChangeNotifier {
  PanelWidths(this._prefs) : _dock = _read(_prefs);

  /// 저장 키 — 앱 공통 목록(`keys_test`)에 있다.
  static const dockKey = 'panel_width_dock';

  /// 사이드바의 폭.
  static const sidebar = 48.0;

  /// 패널 열의 폭. 카드 양옆의 틈([pad]·[handle])까지 센다 — 카드는 이보다 16 좁다.
  static const defaultDock = 440.0;

  /// 패널 열의 최소 폭. 칸들이 넘치지 않는다고 확인한 가장 좁은 폭이다.
  static const minDock = 380.0;
  static const maxDock = 760.0;

  /// 가운데(에디터·터미널)의 최소 폭.
  static const minCenter = 270.0;

  /// 패널과 가운데 사이의 간격 = 구분선(끄는 자리)의 폭.
  static const handle = 8.0;

  /// 카드와 창 가장자리·사이드바 사이의 여백.
  static const pad = 8.0;

  final SharedPreferences _prefs;
  double _dock;

  /// 사용자가 원하는 너비(저장한 값). 화면에 보이는 너비는 [dockFit]이 창 크기에 맞춰 정한다.
  double get dock => _dock;

  Future<void> setDock(double value) async {
    final v = value.clamp(minDock, maxDock);
    if (v == _dock) return;
    _dock = v;
    notifyListeners();
    try {
      await _prefs.setDouble(dockKey, v);
    } on Object {
      // 저장하지 못해도 이번 실행에는 적용된다.
    }
  }

  Future<void> resetDock() => setDock(defaultDock);

  static double _read(SharedPreferences p) {
    final v = p.getDouble(dockKey);
    if (v == null || !v.isFinite) return defaultDock;
    return v.clamp(minDock, maxDock);
  }

  /// 사이드바를 뺀 폭 [area] 안에서 패널 열이 실제로 가질 폭. 가운데가 없으면 전부 쓴다. 있으면 원하는 폭 [preferred]를
  /// [minDock] 이상으로 하되 가운데가 [minCenter]를 지킬 수 있게 줄인다. 창이 너무 좁으면(넓어지는 중) 패널을 우선한다.
  static double dockFit({
    required double area,
    required bool hasCenter,
    required double preferred,
  }) {
    if (!hasCenter) return area;
    final upper = area - minCenter - pad;
    final width = preferred.clamp(minDock, upper < minDock ? minDock : upper);
    final room = area - pad;
    return width > room ? room : width;
  }
}

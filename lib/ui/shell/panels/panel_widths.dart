// 넓은 창의 너비 나누기 (docs/SIDEBAR_LAYOUT.md): 왼쪽(탐색기) · 가운데(에디터, 터미널) · 오른쪽 패널. 패널과 탐색기는 구분선을 끌어 너비를
// 바꾸고, 가운데는 남는 폭을 쓴다. 원하는 너비는 저장하고(다음 실행에도), 창이 좁아지면 그 순간만 최소 너비를 지키는
// 선에서 줄여서 보인다(저장한 값은 그대로 둔다).
// 계산은 화면과 무관한 순수 함수라서 테스트할 수 있다.

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PanelWidths extends ChangeNotifier {
  PanelWidths(this._prefs)
    : _dock = _read(_prefs, dockKey, defaultDock, minDock, maxDock),
      _explorer = _read(_prefs, explorerKey, defaultExplorer, minExplorer, maxExplorer);

  /// 저장 키 — 앱 공통 목록(`keys_test`)에 있다.
  static const dockKey = 'panel_width_dock';
  static const explorerKey = 'panel_width_explorer';

  /// 사이드바의 폭.
  static const sidebar = 48.0;

  /// 패널 열의 폭. 카드 양옆의 틈([pad]·[handle])까지 센다 — 카드는 이보다 16 좁다.
  static const defaultDock = 440.0;

  /// 패널 열의 최소 폭. 칸들이 넘치지 않는다고 확인한 가장 좁은 폭이다.
  static const minDock = 380.0;
  static const maxDock = 760.0;

  /// 탐색기 열의 폭. 가운데와의 틈([handle])까지 센다.
  static const defaultExplorer = 260.0;
  static const minExplorer = 180.0;
  static const maxExplorer = 480.0;

  /// 가운데의 최소 폭.
  static const minCenter = 270.0;

  /// 패널과 가운데 사이의 간격 = 구분선(끄는 자리)의 폭.
  static const handle = 8.0;

  /// 카드와 창 가장자리·사이드바 사이의 여백.
  static const pad = 8.0;

  final SharedPreferences _prefs;
  double _dock;
  double _explorer;

  /// 사용자가 원하는 너비(저장한 값). 화면에 보이는 너비는 [fit]이 창 크기에 맞춰 정한다.
  double get dock => _dock;
  double get explorer => _explorer;

  Future<void> setDock(double value) async {
    final v = value.clamp(minDock, maxDock);
    if (v == _dock) return;
    _dock = v;
    notifyListeners();
    await _store(dockKey, v);
  }

  Future<void> setExplorer(double value) async {
    final v = value.clamp(minExplorer, maxExplorer);
    if (v == _explorer) return;
    _explorer = v;
    notifyListeners();
    await _store(explorerKey, v);
  }

  Future<void> resetDock() => setDock(defaultDock);
  Future<void> resetExplorer() => setExplorer(defaultExplorer);

  Future<void> _store(String key, double v) async {
    try {
      await _prefs.setDouble(key, v);
    } on Object {
      // 저장하지 못해도 이번 실행에는 적용된다.
    }
  }

  static double _read(SharedPreferences p, String key, double fallback, double min, double max) {
    final v = p.getDouble(key);
    if (v == null || !v.isFinite) return fallback;
    return v.clamp(min, max);
  }

  /// 사이드바를 뺀 폭 [area] 안에서 오른쪽 패널 열([dock])과 왼쪽 탐색기 열([explorer])이 실제로 가질 폭. 그쪽에 켠 것이
  /// 없으면 null 을 넘긴다. 가운데([center])가 있으면 남는 폭은 가운데가, 없으면 오른쪽(없으면 왼쪽)이 쓴다.
  /// 자리가 모자라면 탐색기, 패널 순서로 최소 폭까지 줄인다. 그래도 모자라면(창이 넓어지는 중) 패널을 우선한다.
  static ({double dock, double explorer}) fit({
    required double area,
    double? dock,
    double? explorer,
    bool center = true,
  }) {
    final room = area < pad ? 0.0 : area - pad; // 오른쪽 끝 여백
    double within(double preferred, double min, double upper) => preferred.clamp(min, upper < min ? min : upper);
    if (!center) {
      if (explorer == null) return (dock: dock == null ? 0 : area, explorer: 0);
      if (dock == null) return (dock: 0, explorer: room);
      // 두 열 사이의 틈은 탐색기 열에 들어 있어서 패널 열이 그만큼(handle) 겹쳐 센다.
      final most = (room + handle - minDock).clamp(0.0, room);
      final side = within(explorer, minExplorer, most).clamp(0.0, most);
      return (dock: room + handle - side, explorer: side);
    }
    final side = explorer == null
        ? 0.0
        : within(explorer, minExplorer, room - minCenter - (dock == null ? 0 : minDock));
    final right = dock == null ? 0.0 : within(dock, minDock, room - minCenter - side).clamp(0.0, room);
    return (dock: right, explorer: side.clamp(0.0, room - right));
  }
}

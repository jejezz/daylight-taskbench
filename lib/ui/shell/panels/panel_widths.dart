// 패널 너비 나누기 (docs/SIDEBAR_LAYOUT.md §2.3): 왼쪽 · 가운데(에디터, 터미널) · 오른쪽. 양쪽은 구분선을 끌어 너비를 바꾸고,
// 가운데는 남는 폭을 쓴다. 원하는 너비는 저장하고(다음 실행에도), 창이 좁아지면 그 순간만 최소 너비를 지키는 선에서
// 줄여서 보인다(저장한 값은 그대로 둔다).
// 계산은 화면과 무관한 순수 함수라서 테스트할 수 있다.

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 폭을 따로 기억하는 열. 탐색기만 있는 자리는 좁아도 되므로 어느 쪽에 있든 [explorer]다.
/// 폭은 카드와 그 옆의 틈([gap])까지 센다.
enum PanelColumn {
  explorer(PanelWidths.explorerKey, normal: 260, min: 204, max: 480, gap: PanelWidths.handle),
  left(PanelWidths.leftKey, normal: 440, min: 380, max: 760, gap: PanelWidths.pad + PanelWidths.handle),
  right(PanelWidths.dockKey, normal: 440, min: 380, max: 760, gap: PanelWidths.pad + PanelWidths.handle);

  const PanelColumn(this.key, {required this.normal, required this.min, required this.max, required this.gap});

  final String key;

  /// 기본 폭.
  final double normal;

  /// 최소 폭. 칸들이 넘치지 않는다고 확인한 가장 좁은 폭이고, 탐색기는 머리줄 단추가 모두 들어가는 폭이다.
  final double min;
  final double max;
  final double gap;

  double get minCard => min - gap;
}

/// 열 하나와 원하는 폭.
typedef ColumnWidth = ({PanelColumn column, double width});

class PanelWidths extends ChangeNotifier {
  PanelWidths(this._prefs) : _width = {for (final c in PanelColumn.values) c: _read(_prefs, c)};

  /// 저장 키 — 앱 공통 목록(`keys_test`)에 있다. 오른쪽은 패널이 한 자리이던 때의 키를 이어 쓴다.
  static const dockKey = 'panel_width_dock';
  static const leftKey = 'panel_width_left';
  static const explorerKey = 'panel_width_explorer';

  /// 사이드바의 폭.
  static const sidebar = 48.0;

  /// 가운데의 최소 폭.
  static const minCenter = 270.0;

  /// 카드와 카드 사이의 간격 = 구분선(끄는 자리)의 폭.
  static const handle = 8.0;

  /// 카드와 창 가장자리·사이드바 사이의 여백.
  static const pad = 8.0;

  final SharedPreferences _prefs;
  final Map<PanelColumn, double> _width;

  /// 사용자가 원하는 너비(저장한 값). 화면에 보이는 너비는 [fit]이 창 크기에 맞춰 정한다.
  double of(PanelColumn c) => _width[c]!;

  Future<void> set(PanelColumn c, double value) async {
    final v = value.clamp(c.min, c.max);
    if (v == _width[c]) return;
    _width[c] = v;
    notifyListeners();
    try {
      await _prefs.setDouble(c.key, v);
    } on Object {
      // 저장하지 못해도 이번 실행에는 적용된다.
    }
  }

  Future<void> reset(PanelColumn c) => set(c, c.normal);

  static double _read(SharedPreferences p, PanelColumn c) {
    final v = p.getDouble(c.key);
    if (v == null || !v.isFinite) return c.normal;
    return v.clamp(c.min, c.max);
  }

  /// 사이드바를 뺀 폭 [area] 안에서 왼쪽과 오른쪽 **카드**가 실제로 가질 폭. 그쪽에 켠 것이 없으면 null 을 넘긴다.
  /// 가운데([center])가 있으면 남는 폭은 가운데가 쓴다. 없으면 [leftIsFixed]가 아닌 쪽이 쓴다.
  /// 자리가 모자라면 탐색기(없으면 왼쪽), 다른 쪽 순서로 최소 폭까지 줄인다. 그래도 모자라면(창이 넓어지는 중) 뒤쪽을 우선한다.
  static ({double left, double right}) fit({
    required double area,
    ColumnWidth? left,
    ColumnWidth? right,
    bool center = true,
  }) {
    final inner = (area - pad * 2).clamp(0.0, double.infinity);
    double within(ColumnWidth c, double upper) {
      final min = c.column.minCard;
      return (c.width - c.column.gap).clamp(min, upper < min ? min : upper);
    }

    if (left == null && right == null) return (left: 0, right: 0);
    if (left == null || right == null) {
      final only = left ?? right!;
      final card = center ? within(only, inner - handle - minCenter).clamp(0.0, (inner - handle).clamp(0.0, inner)) : inner;
      return left == null ? (left: 0, right: card) : (left: card, right: 0);
    }
    final leftFirst = leftIsFixed(left.column, right.column);
    final first = leftFirst ? left : right;
    final second = leftFirst ? right : left;
    final room = (inner - handle * (center ? 2 : 1)).clamp(0.0, inner);
    final keep = center ? minCenter : 0.0;
    final wanted = within(first, room - keep - second.column.minCard);
    final b = center
        ? within(second, room - keep - wanted).clamp(0.0, room)
        : (room - wanted).clamp(second.column.minCard.clamp(0.0, room), room);
    final a = wanted.clamp(0.0, room - b);
    return leftFirst ? (left: a, right: b) : (left: b, right: a);
  }

  /// 가운데가 없을 때 폭이 정해진 쪽이 왼쪽인가. 탐색기가 오른쪽에 있을 때만 오른쪽이다.
  static bool leftIsFixed(PanelColumn left, PanelColumn right) => right != PanelColumn.explorer;
}

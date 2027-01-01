// 어떤 패널을 켰고 어디에 두는지, 거기서 **파생되는 창 모드** (docs/SIDEBAR_LAYOUT.md).
// 패널은 서로 상관없이 켜고 끈다. 같은 자리에 여러 개면 탭으로 묶여 하나씩 보이고, 다른 자리면 나란히 보인다.
// 에디터와 터미널은 늘 가운데다. 상태는 여기 하나에만 두고 셸·창 크기 조절·설정 창이 읽는다.

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../window/window_mode.dart' show WindowMode;
import 'panel_widths.dart' show PanelColumn;

/// 사이드바를 두는 쪽. 패널의 자리는 바뀌지 않는다.
enum SidebarSide {
  left,
  right;

  SidebarSide get opposite => this == left ? right : left;
}

/// 패널을 두는 자리. 가운데는 에디터와 터미널만 쓴다.
enum PanelSide { left, center, right }

/// 켜고 끄는 패널. 탭과 사이드바의 순서이기도 하다.
enum PanelId { make, git, runner, explorer, editor, terminal, remote, notices }

/// 자리마다 켠 것 ([PanelLayout.places]). 저장소를 열지 않았으면 [noPlaces].
typedef PanelPlaces = ({PanelColumn? left, bool center, PanelColumn? right});

const PanelPlaces noPlaces = (left: null, center: false, right: null);

/// 창 폭이 바뀔 때 왼쪽 가장자리를 고정하는가(= 오른쪽으로 늘어나는가). 그대로 남는 패널이 화면에서 움직이지 않는 쪽을 고른다.
/// 오른쪽 패널이 남으면 오른쪽을, 아니고 왼쪽 패널이 남으면 왼쪽을 고정한다. 가운데만 남으면 바뀐 쪽의 반대쪽이다.
bool fixesLeftEdge(PanelPlaces from, PanelPlaces to) {
  if (from.right != null && from.right == to.right) return false;
  if (from.left != null && from.left == to.left) return true;
  if (from.center && to.center) return from.left == to.left && from.right != to.right;
  // 남는 것이 없다 (시작 화면을 오갈 때). 왼쪽에만 패널을 쓰고 있으면 왼쪽이다.
  return from.right == null && to.right == null && (from.left ?? to.left) != null;
}

class PanelLayout extends ChangeNotifier {
  /// 무엇을 켰는지는 **저장하지 않는다** — 앱은 항상 패널 하나만 있는 좁은 창으로 시작한다.
  /// 저장하는 것은 사이드바 위치, 패널을 두는 쪽, 내장 에디터 설정뿐이다.
  PanelLayout(this._prefs)
    : _sidebarSide = SidebarSide.values.asNameMap()[_prefs.getString(sidebarSideKey)] ?? SidebarSide.left,
      _embeddedEditor = _prefs.getBool(embeddedEditorKey) ?? true,
      _left = _readLeft(_prefs);

  /// 저장 키 — 앱 공통 목록(`keys_test`)에 있다.
  static const embeddedEditorKey = 'editor_embedded';
  static const sidebarSideKey = 'sidebar_side';

  /// 왼쪽에 둔 패널들. 없으면 기본 배치다.
  static const leftKey = 'panel_left';

  static const _defaultLeft = {PanelId.explorer};

  /// 에디터와 터미널은 늘 가운데다.
  static bool isMovable(PanelId id) => id != PanelId.editor && id != PanelId.terminal;

  static Set<PanelId> _readLeft(SharedPreferences prefs) {
    final names = prefs.getStringList(leftKey);
    if (names == null) return {..._defaultLeft};
    return {for (final id in PanelId.values) if (isMovable(id) && names.contains(id.name)) id};
  }

  final SharedPreferences _prefs;
  SidebarSide _sidebarSide;

  /// 켜 둔 패널. 나중에 고른 것이 뒤에 있다 — 한 자리에서 마지막에 있는 것이 보인다.
  final List<PanelId> _open = [PanelId.git];
  bool _embeddedEditor;
  Set<PanelId> _left;

  /// 패널을 두는 자리.
  PanelSide sideOf(PanelId id) {
    if (!isMovable(id)) return PanelSide.center;
    return _left.contains(id) ? PanelSide.left : PanelSide.right;
  }

  /// 옮길 수 있는가. 켠 것이 이것 하나뿐이면 어느 쪽에 두어도 같은 화면이라 옮기지 않는다.
  bool canMove(PanelId id) => isMovable(id) && PanelId.values.any((other) => other != id && isOpen(other));

  /// [id]를 [side]에 두고 거기서 앞으로 가져온다. 자리는 저장한다.
  void move(PanelId id, PanelSide side) {
    if (!isMovable(id) || side == PanelSide.center || side == sideOf(id)) return;
    side == PanelSide.left ? _left.add(id) : _left.remove(id);
    if (_open.remove(id)) _open.add(id);
    _prefs.setStringList(leftKey, [for (final id in PanelId.values) if (_left.contains(id)) id.name]);
    notifyListeners();
  }

  bool get isDefaultPlaces => _left.length == _defaultLeft.length && _left.containsAll(_defaultLeft);

  /// 패널을 모두 처음 자리로 돌린다. 무엇을 켰는지는 그대로다.
  void resetPlaces() {
    if (isDefaultPlaces) return;
    _left = {..._defaultLeft};
    _prefs.remove(leftKey);
    notifyListeners();
  }

  /// 이쪽의 폭을 어느 열로 기억하는가. 켠 것이 없으면 null. 보이는 탭이 아니라 켜 둔 것으로 정해서 탭을 바꿔도 폭이 그대로다.
  PanelColumn? columnOf(PanelSide side) {
    final open = openOn(side);
    if (open.isEmpty || side == PanelSide.center) return null;
    if (open.length == 1 && open.single == PanelId.explorer) return PanelColumn.explorer;
    return side == PanelSide.left ? PanelColumn.left : PanelColumn.right;
  }

  /// 내장 에디터를 끄면 에디터는 켜 둔 값이 있어도 없는 것이다.
  bool _exists(PanelId id) => id != PanelId.editor || _embeddedEditor;

  /// 켜 두었는가. 탭 뒤에 가려져 있어도 켜진 것이다.
  bool isOpen(PanelId id) => _exists(id) && _open.contains(id);

  /// 지금 보이는가.
  bool isShown(PanelId id) => front(sideOf(id)) == id;

  /// 이쪽에 켜 둔 패널들 (탭 순서).
  List<PanelId> openOn(PanelSide side) => [
    for (final id in PanelId.values)
      if (isOpen(id) && sideOf(id) == side) id,
  ];

  /// 이쪽에 보이는 패널. 켠 것이 없으면 null.
  PanelId? front(PanelSide side) => _open.where((id) => _exists(id) && sideOf(id) == side).lastOrNull;

  /// 켜고 앞으로 가져온다. 다른 자리는 그대로다.
  void show(PanelId id) {
    if (!_exists(id) || isShown(id)) return;
    _open
      ..remove(id)
      ..add(id);
    notifyListeners();
  }

  /// 끈다. 같은 자리에 켜 둔 것이 있으면 직전에 보던 것이 나온다.
  void close(PanelId id) {
    if (_open.remove(id)) notifyListeners();
  }

  /// 사이드바 아이콘과 단축키: 보이면 끄고, 꺼졌거나 탭 뒤에 있으면 보인다.
  void toggle(PanelId id) => isShown(id) ? close(id) : show(id);

  /// [from]을 끄고 [to]를 보인다. 창 크기가 두 번 바뀌지 않도록 한 번만 알린다.
  void replace(PanelId from, PanelId to) {
    _open.remove(from);
    _open
      ..remove(to)
      ..add(to);
    notifyListeners();
  }

  /// 설정 "내장 에디터 사용". 끄면 에디터가 없고 파일은 외부 VS Code로 열린다.
  bool get embeddedEditor => _embeddedEditor;

  void setEmbeddedEditor(bool on) {
    if (on == _embeddedEditor) return;
    _embeddedEditor = on;
    _prefs.setBool(embeddedEditorKey, on);
    notifyListeners();
  }

  /// 창 크기 모드: 가운데가 있으면 넓은 창, 양쪽에 패널이 있으면 중간, 하나뿐이면 좁은 창.
  /// 양쪽이 모두 (탐색기가 아닌) 넓은 패널이면 그만큼 더 넓은 것을 쓴다.
  WindowMode get windowMode {
    final left = columnOf(PanelSide.left), right = columnOf(PanelSide.right);
    final wide = left == PanelColumn.left && right == PanelColumn.right;
    if (front(PanelSide.center) != null) return wide ? WindowMode.expandedWide : WindowMode.expanded;
    if (left == null || right == null) return WindowMode.dock;
    return wide ? WindowMode.pairWide : WindowMode.pair;
  }

  /// 지금 무엇이 어느 자리에 있는가.
  PanelPlaces get places => (
    left: columnOf(PanelSide.left),
    center: front(PanelSide.center) != null,
    right: columnOf(PanelSide.right),
  );

  /// 파일을 내장 에디터로 열 상황인가. 가운데나 탐색기를 켜 두었으면 그렇고, 아니면 옆에 둔 외부 편집기로 연다.
  bool get opensInEditor => _embeddedEditor && (front(PanelSide.center) != null || isOpen(PanelId.explorer));

  SidebarSide get sidebarSide => _sidebarSide;

  /// 사이드바를 옮긴다. 패널은 그 자리에 그대로 있다.
  void setSidebarSide(SidebarSide side) {
    if (side == _sidebarSide) return;
    _sidebarSide = side;
    _prefs.setString(sidebarSideKey, side.name);
    notifyListeners();
  }
}

class PanelLayoutScope extends InheritedNotifier<PanelLayout> {
  const PanelLayoutScope({
    super.key,
    required PanelLayout panels,
    required super.child,
  }) : super(notifier: panels);

  static PanelLayout of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PanelLayoutScope>()!.notifier!;

  static PanelLayout? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PanelLayoutScope>()?.notifier;
}

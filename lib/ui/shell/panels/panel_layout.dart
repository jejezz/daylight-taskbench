// 어떤 패널을 켰고 어느 쪽에 두는지, 에디터를 켰는지, 거기서 **파생되는 창 모드** (docs/SIDEBAR_LAYOUT.md).
// 패널은 서로 상관없이 켜고 끈다. 같은 쪽에 여러 개면 탭으로 묶여 하나씩 보이고, 다른 쪽이면 나란히 보인다.
// 에디터는 늘 가운데다. 상태는 여기 하나에만 두고 셸·창 크기 조절·설정 창이 읽는다.

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../window/window_mode.dart' show WindowMode;

/// 사이드바를 두는 쪽. 패널과 에디터의 자리는 바뀌지 않는다.
enum SidebarSide {
  left,
  right;

  SidebarSide get opposite => this == left ? right : left;
}

/// 에디터의 왼쪽과 오른쪽.
enum PanelSide { left, right }

/// 켜고 끄는 패널. 탭과 사이드바의 순서이기도 하다.
enum PanelId { git, runner, explorer, terminal, remote, notices }

class PanelLayout extends ChangeNotifier {
  /// 무엇을 켰는지는 **저장하지 않는다** — 앱은 항상 패널 하나만 있는 좁은 창으로 시작한다.
  /// 저장하는 것은 사이드바 위치와 내장 에디터 설정뿐이다.
  PanelLayout(this._prefs)
    : _sidebarSide = SidebarSide.values.asNameMap()[_prefs.getString(sidebarSideKey)] ?? SidebarSide.left,
      _embeddedEditor = _prefs.getBool(embeddedEditorKey) ?? true;

  /// 저장 키 — 앱 공통 목록(`keys_test`)에 있다.
  static const embeddedEditorKey = 'editor_embedded';
  static const sidebarSideKey = 'sidebar_side';

  final SharedPreferences _prefs;
  SidebarSide _sidebarSide;

  /// 켜 둔 패널. 나중에 고른 것이 뒤에 있다 — 한쪽에서 마지막에 있는 것이 보인다.
  final List<PanelId> _open = [PanelId.git];
  bool _editor = false;
  bool _embeddedEditor;

  /// 패널을 두는 쪽. 옮기기는 아직 없다 (§5의 8단계).
  PanelSide sideOf(PanelId id) => id == PanelId.explorer ? PanelSide.left : PanelSide.right;

  /// 켜 두었는가. 탭 뒤에 가려져 있어도 켜진 것이다.
  bool isOpen(PanelId id) => _open.contains(id);

  /// 지금 보이는가.
  bool isShown(PanelId id) => front(sideOf(id)) == id;

  /// 이쪽에 켜 둔 패널들 (탭 순서).
  List<PanelId> openOn(PanelSide side) => [
    for (final id in PanelId.values)
      if (isOpen(id) && sideOf(id) == side) id,
  ];

  /// 이쪽에 보이는 패널. 켠 것이 없으면 null.
  PanelId? front(PanelSide side) => _open.where((id) => sideOf(id) == side).lastOrNull;

  /// 켜고 앞으로 가져온다. 다른 쪽과 에디터는 그대로다.
  void show(PanelId id) {
    if (isShown(id)) return;
    _open
      ..remove(id)
      ..add(id);
    notifyListeners();
  }

  /// 끈다. 같은 쪽에 켜 둔 것이 있으면 직전에 보던 것이 나온다.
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

  /// 에디터를 켜 두었는지. 내장 에디터를 끄면 켜 둔 값이 있어도 보이지 않는다.
  bool get editor => _editor;
  bool get editorShown => _editor && _embeddedEditor;

  /// 설정 "내장 에디터 사용". 끄면 에디터가 없고 파일은 외부 VS Code로 열린다.
  bool get embeddedEditor => _embeddedEditor;

  void setEditor(bool on) {
    if (on == _editor) return;
    _editor = on;
    notifyListeners();
  }

  /// 내장 에디터를 껐다면 아무 일도 하지 않는다.
  void toggleEditor() {
    if (_embeddedEditor) setEditor(!_editor);
  }

  void setEmbeddedEditor(bool on) {
    if (on == _embeddedEditor) return;
    _embeddedEditor = on;
    _prefs.setBool(embeddedEditorKey, on);
    notifyListeners();
  }

  /// 창 크기 모드: 에디터가 있으면 넓은 창, 양쪽에 패널이 있으면 중간, 하나뿐이면 좁은 창.
  WindowMode get windowMode {
    if (editorShown) return WindowMode.expanded;
    return PanelSide.values.every((s) => front(s) != null) ? WindowMode.pair : WindowMode.dock;
  }

  /// 파일을 내장 에디터로 열 상황인가. 에디터나 탐색기를 켜 두었으면 그렇고, 아니면 옆에 둔 외부 편집기로 연다.
  bool get opensInEditor => _embeddedEditor && (_editor || isOpen(PanelId.explorer));

  SidebarSide get sidebarSide => _sidebarSide;

  /// 사이드바를 옮긴다. 패널과 에디터는 그 자리에 그대로 있다.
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

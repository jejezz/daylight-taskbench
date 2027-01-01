// 패널 자리에 무엇을 보이는지, 탐색기와 가운데(에디터·터미널)를 켰는지, 거기서 **파생되는 창 모드** (docs/SIDEBAR_LAYOUT.md).
// 창 모드는 설정값이 아니다 — 가운데가 보이면 넓은 창, 아니면 좁은 창이다. 패널에 무엇을 보이든 창 크기는 그대로다.
// 상태는 여기 하나에만 두고 셸·창 크기 조절·설정 창이 읽는다.

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../window/window_mode.dart' show WindowMode;

/// 가운데 영역에 보이는 것. 에디터와 터미널은 동시에 보이지 않고 서로 전환된다.
enum CenterView { editor, terminal }

/// 사이드바를 두는 쪽. 패널·가운데·탐색기의 자리는 바뀌지 않는다.
enum SidebarSide {
  left,
  right;

  SidebarSide get opposite => this == left ? right : left;
}

/// 가운데 왼쪽의 패널 자리에 보이는 것. 서로 자리를 바꾼다. [dock]은 마지막으로 고른 칸(Git·Runner)이다.
/// 탐색기는 가운데 오른쪽에 따로 있다.
enum PanelView { dock, remote, notices }

class PanelLayout extends ChangeNotifier {
  /// 탐색기·에디터·터미널 켜짐은 **저장하지 않는다** — 앱은 항상 도킹 모드(기본 화면)로 시작한다.
  /// 저장하는 것은 사이드바 위치, 내장 에디터 설정, 가운데에서 마지막으로 본 쪽뿐이다.
  PanelLayout(this._prefs)
    : _sidebarSide = SidebarSide.values.asNameMap()[_prefs.getString(sidebarSideKey)] ?? SidebarSide.left,
      _embeddedEditor = _prefs.getBool(embeddedEditorKey) ?? true,
      _preferred =
          CenterView.values.asNameMap()[_prefs.getString(centerKey)] ??
          CenterView.editor;

  /// 저장 키 — 앱 공통 목록(`keys_test`)에 있다.
  static const centerKey = 'panel_center';
  static const embeddedEditorKey = 'editor_embedded';
  static const sidebarSideKey = 'sidebar_side';

  final SharedPreferences _prefs;
  SidebarSide _sidebarSide;
  PanelView _view = PanelView.dock;
  bool _explorer = false;

  /// 좁은 창에서 탐색기가 패널 자리를 쓰는가 (자리가 하나뿐이라 나중에 고른 쪽이 보인다).
  bool _explorerFront = false;
  bool _editor = false;
  bool _terminal = false;
  bool _embeddedEditor;
  CenterView _preferred;

  PanelView get view => _view;

  /// 탐색기가 보이는가. 가운데가 있으면 그 오른쪽에, 없으면 패널 자리에 보인다.
  bool get explorer => _explorer && (hasCenter || _explorerFront);

  /// 좁은 창이라 탐색기가 패널을 가리고 있다.
  bool get explorerCovers => explorer && !hasCenter;

  /// 패널 자리에 실제로 보이는 것. 탐색기가 가렸으면 null.
  PanelView? get shownView => explorerCovers ? null : _view;

  /// 에디터 패널을 켜 두었는지. 내장 에디터를 끄면 켜 둔 값이 있어도 보이지 않는다.
  bool get editor => _editor;
  bool get terminal => _terminal;

  /// 설정 "내장 에디터 사용". 끄면 에디터 패널이 없고 파일은 외부 VS Code로 열린다.
  bool get embeddedEditor => _embeddedEditor;

  bool get editorShown => _editor && _embeddedEditor;
  bool get terminalShown => _terminal;
  bool get hasCenter => editorShown || terminalShown;

  /// 가운데에 지금 보이는 것. 둘 다 켜져 있으면 마지막으로 고른 쪽, 없으면 null.
  CenterView? get center {
    if (editorShown && terminalShown) return _preferred;
    if (editorShown) return CenterView.editor;
    if (terminalShown) return CenterView.terminal;
    return null;
  }

  /// 에디터와 터미널이 둘 다 켜져 있어 전환 단추가 필요한 상태.
  bool get canSwitchCenter => editorShown && terminalShown;

  /// 창 크기 모드. 가운데가 있으면 넓은 창, 없으면 좁은 창.
  WindowMode get windowMode => hasCenter ? WindowMode.expanded : WindowMode.dock;

  /// 파일을 내장 에디터로 열 상황인가. 탐색기나 에디터 자리를 쓰는 중이면 그렇고, 좁은 창에서 Git·Runner 만 보는 중이면
  /// 옆에 둔 외부 편집기로 연다.
  bool get opensInEditor => _embeddedEditor && (explorer || hasCenter);

  SidebarSide get sidebarSide => _sidebarSide;

  /// 사이드바를 옮긴다. 패널·가운데·탐색기는 그 자리에 그대로 있다.
  void setSidebarSide(SidebarSide side) {
    if (side == _sidebarSide) return;
    _sidebarSide = side;
    _prefs.setString(sidebarSideKey, side.name);
    notifyListeners();
  }

  /// 패널을 바꾼다. [PanelView.dock]이면 보던 칸으로 돌아간다. 좁은 창에서 탐색기를 보던 중이면 그 자리를 대신한다.
  void show(PanelView view) {
    final covered = explorerCovers;
    _explorerFront = false; // 편집기를 꺼서 자리가 하나가 되면 방금 고른 패널이 보인다
    if (view == _view && !covered) return;
    if (covered) _explorer = false;
    _view = view;
    notifyListeners();
  }

  void setExplorer(bool on) {
    if (on == explorer) return;
    _explorer = _explorerFront = on;
    notifyListeners();
  }

  /// 켜면 가운데에 바로 그 패널이 나타난다 (마지막 선택으로 기억).
  void setEditor(bool on) {
    if (on == _editor) return;
    _editor = on;
    if (on) _remember(CenterView.editor);
    notifyListeners();
  }

  void setTerminal(bool on) {
    if (on == _terminal) return;
    _terminal = on;
    if (on) _remember(CenterView.terminal);
    notifyListeners();
  }

  /// 가운데 전환 단추. 둘 다 켜져 있지 않으면 아무 일도 하지 않는다.
  void showCenter(CenterView view) {
    if (!canSwitchCenter || view == _preferred) return;
    _remember(view);
    notifyListeners();
  }

  /// 사이드바의 "에디터 / 터미널": 보이면 둘 다 끄고, 없으면 둘 다 켠다 (보이는 쪽은 마지막에 고른 쪽).
  /// 내장 에디터를 껐으면 터미널만 켠다. 창 크기가 두 번 바뀌지 않도록 알림은 한 번만 보낸다.
  void toggleCenter() {
    final on = !hasCenter;
    _editor = on && _embeddedEditor;
    _terminal = on;
    notifyListeners();
  }

  /// 탐색기를 보이거나 끈다. 좁은 창에서는 보던 패널로 돌아간다.
  void toggleExplorer() => setExplorer(!explorer);

  /// 단축키: 에디터를 보이거나 끈다. 지금 보이는 중이면 끄고, 켜져 있지만 터미널 뒤에 있으면 앞으로 가져오고, 꺼져 있으면
  /// 켠다(켜면 바로 보인다). 내장 에디터를 껐다면 아무 일도 하지 않는다.
  void toggleEditor() {
    if (!_embeddedEditor) return;
    if (!_editor) {
      setEditor(true);
    } else if (center == CenterView.editor) {
      setEditor(false);
    } else {
      showCenter(CenterView.editor);
    }
  }

  /// 단축키: 터미널을 보이거나 끈다 ([toggleEditor]와 같은 규칙).
  void toggleTerminal() {
    if (!_terminal) {
      setTerminal(true);
    } else if (center == CenterView.terminal) {
      setTerminal(false);
    } else {
      showCenter(CenterView.terminal);
    }
  }

  void setEmbeddedEditor(bool on) {
    if (on == _embeddedEditor) return;
    _embeddedEditor = on;
    _prefs.setBool(embeddedEditorKey, on);
    notifyListeners();
  }

  void _remember(CenterView view) {
    _preferred = view;
    _prefs.setString(centerKey, view.name);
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

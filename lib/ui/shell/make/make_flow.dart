// 만들기 위저드의 상태: 무엇을 골랐고 어느 단계인가 (docs/RELEASE_WIZARD.md §2).
// 빌드와 실행의 상태는 갖지 않는다 — 그것은 각 실행기 칸의 것이다.

import 'package:flutter/foundation.dart';

import '../../../core/run_session.dart' show RunEnd;
import '../../../docks/dock_module.dart' show MakeKind;
import '../../../workspace/workspace.dart';

enum MakeStep { choose, make }

class MakeFlow extends ChangeNotifier {
  MakeFlow(this._ws) {
    _ws.addListener(_onWorkspace);
    _onWorkspace();
  }

  /// 저장소마다 마지막에 고른 종류 (`make_kind:<저장소>`).
  static const kindKey = 'make_kind';
  static String _keyFor(String? root) => '$kindKey:$root';

  final Workspace _ws;
  String? _root;

  /// 처음에는 아무것도 올리지 않는 로컬이다.
  MakeKind kind = MakeKind.local;

  /// 고른 브랜치 (목록의 키). null이면 지금 브랜치.
  String? branch;
  MakeStep step = MakeStep.choose;

  /// 만드는 칸. 첫 화면으로 돌아와도 남아 있어 진행 화면으로 되돌아갈 수 있다.
  String? runnerId;

  /// 이 위저드에서 시작한 일이 끝난 모양. 사용자가 멈췄으면 null.
  RunEnd? result;

  void _onWorkspace() {
    final root = _ws.root;
    if (root == _root) return;
    _root = root;
    kind = MakeKind.values.asNameMap()[_ws.prefs.getString(_keyFor(root))] ?? MakeKind.local;
    branch = null;
    step = MakeStep.choose;
    runnerId = null;
    result = null;
    confirmed = false;
    notifyListeners();
  }

  void setKind(MakeKind value) {
    kind = value;
    if (_root != null) _ws.prefs.setString(_keyFor(_root), value.name);
    notifyListeners();
  }

  void setBranch(String? value) {
    branch = value;
    notifyListeners();
  }

  /// 두 번째 화면으로 간다. 브랜치는 이미 전환했다.
  void enter(MakeKind made, String runner) {
    kind = made;
    branch = null;
    runnerId = runner;
    result = null;
    confirmed = false;
    step = MakeStep.make;
    notifyListeners();
  }

  /// 릴리스 화면으로 간다. 진행은 Git 칸이 쥐고 있어 여기서는 화면만 바꾼다.
  void enterRelease() {
    setKind(MakeKind.release);
    branch = null;
    runnerId = null;
    result = null;
    confirmed = false;
    step = MakeStep.make;
    notifyListeners();
  }

  /// 도는 일을 두고 첫 화면에 왔다가 돌아간다.
  void resume() {
    step = MakeStep.make;
    notifyListeners();
  }

  void back() {
    step = MakeStep.choose;
    notifyListeners();
  }

  /// 실행기 칸의 일이 끝났다 (셸이 알린다).
  void ended(String dockId, RunEnd end) {
    if (dockId != runnerId) return;
    result = end;
    if (!end.ok) confirmed = false;
    notifyListeners();
  }

  /// 마지막 실행을 사용자가 확인했다. 도는 앱을 멈춰도(결과가 없어도) 다음 일을 권할 수 있다.
  bool confirmed = false;

  void confirm() {
    confirmed = true;
    notifyListeners();
  }

  /// 다시 시작했다 — 지난 결과는 이번 것이 아니다.
  void started() => result = null;

  @override
  void dispose() {
    _ws.removeListener(_onWorkspace);
    super.dispose();
  }
}

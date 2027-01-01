// 패널·가운데 상태와 거기서 파생되는 창 모드 (docs/SIDEBAR_LAYOUT.md).

import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_widths.dart';
import 'package:daylight_taskbench/window/window_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PanelLayout> _layout([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return PanelLayout(await SharedPreferences.getInstance());
}

void main() {
  test('처음에는 Git 하나만 있는 좁은 창이다', () async {
    final p = await _layout();
    expect([for (final id in PanelId.values) if (p.isOpen(id)) id], [PanelId.git]);
    expect(p.isShown(PanelId.editor), isFalse);
    expect(p.windowMode, WindowMode.dock);
  });

  test('처음 자리: 탐색기는 왼쪽, 에디터와 터미널은 가운데, 나머지는 오른쪽', () async {
    final p = await _layout();
    expect([for (final id in PanelId.values) if (p.sideOf(id) == PanelSide.center) id], [PanelId.editor, PanelId.terminal]);
    expect([for (final id in PanelId.values) if (p.sideOf(id) == PanelSide.left) id], [PanelId.explorer]);
  });

  test('같은 쪽은 탭으로 묶이고 나중에 고른 것이 보인다. 닫으면 직전에 보던 것이 나온다', () async {
    final p = await _layout();
    p
      ..show(PanelId.notices)
      ..show(PanelId.runner)
      ..show(PanelId.git);
    expect(p.openOn(PanelSide.right), [PanelId.git, PanelId.runner, PanelId.notices]); // 탭 순서는 늘 같다
    expect(p.front(PanelSide.right), PanelId.git);
    p.close(PanelId.git);
    expect(p.front(PanelSide.right), PanelId.runner);
    p.close(PanelId.notices); // 가려진 것을 닫아도 보던 것은 그대로
    expect(p.front(PanelSide.right), PanelId.runner);
  });

  test('다른 쪽은 서로 상관없다', () async {
    final p = await _layout();
    p.show(PanelId.explorer);
    expect([p.isShown(PanelId.explorer), p.isShown(PanelId.git)], [true, true]);
    p.close(PanelId.git);
    expect([p.isShown(PanelId.explorer), p.front(PanelSide.right)], [true, null]);
  });

  test('창 모드: 한쪽이면 좁은 창, 양쪽이면 중간, 에디터를 켜면 넓은 창. 모두 꺼도 좁은 창', () async {
    final p = await _layout();
    p
      ..show(PanelId.remote)
      ..show(PanelId.runner);
    expect(p.windowMode, WindowMode.dock); // 탭은 자리가 하나다
    p.show(PanelId.explorer);
    expect(p.windowMode, WindowMode.pair);
    p.show(PanelId.editor);
    expect(p.windowMode, WindowMode.expanded);
    p
      ..close(PanelId.editor)
      ..close(PanelId.explorer);
    expect(p.windowMode, WindowMode.dock);
    for (final id in PanelId.values) {
      p.close(id);
    }
    expect(p.windowMode, WindowMode.dock);
    p.show(PanelId.editor);
    expect(p.windowMode, WindowMode.expanded); // 에디터만
    p
      ..close(PanelId.editor)
      ..show(PanelId.terminal);
    expect(p.windowMode, WindowMode.expanded); // 터미널만
  });

  test('내장 에디터로 여는 때: 탐색기나 에디터를 켰고, 내장 에디터를 쓸 때만', () async {
    final p = await _layout();
    expect(p.opensInEditor, isFalse); // Git·Runner 만 — 옆에 둔 외부 편집기로
    p.show(PanelId.terminal);
    expect(p.opensInEditor, isTrue); // 가운데를 쓰는 중이다
    p
      ..close(PanelId.terminal)
      ..show(PanelId.explorer);
    expect(p.opensInEditor, isTrue);
    p
      ..close(PanelId.explorer)
      ..show(PanelId.editor);
    expect(p.opensInEditor, isTrue);
    p.setEmbeddedEditor(false);
    expect(p.opensInEditor, isFalse);
  });

  test('내장 에디터를 끄면 에디터가 보이지 않는다 (켜 둔 값은 남는다)', () async {
    final p = await _layout();
    p
      ..show(PanelId.editor)
      ..setEmbeddedEditor(false);
    expect([p.isOpen(PanelId.editor), p.isShown(PanelId.editor), p.windowMode], [false, false, WindowMode.dock]);
    p.setEmbeddedEditor(true);
    expect(p.isShown(PanelId.editor), isTrue);
  });

  test('무엇을 켰는지는 저장하지 않는다 — 다시 시작하면 항상 좁은 창이다', () async {
    final p = await _layout();
    p
      ..show(PanelId.explorer)
      ..show(PanelId.editor)
      ..setEmbeddedEditor(false);
    final again = PanelLayout(await SharedPreferences.getInstance());
    expect([again.isOpen(PanelId.explorer), again.isOpen(PanelId.editor), again.embeddedEditor], [false, false, false]);
    expect(again.windowMode, WindowMode.dock);
  });

  test('바뀔 때만 한 번 알린다', () async {
    final p = await _layout();
    var n = 0;
    p.addListener(() => n++);
    p
      ..close(PanelId.explorer) // 이미 꺼짐
      ..show(PanelId.git) // 이미 보임
      ..close(PanelId.editor);
    expect(n, 0);
    p.show(PanelId.explorer);
    expect(n, 1);
    p.replace(PanelId.git, PanelId.runner);
    expect(n, 2);
    expect([p.isOpen(PanelId.git), p.isShown(PanelId.runner)], [false, true]);
  });

  test('옮기기: 그쪽에서 앞에 오고, 한 번만 알리고, 다시 시작해도 남는다. 되돌리면 지운다', () async {
    final p = await _layout();
    p
      ..show(PanelId.runner)
      ..show(PanelId.explorer);
    var n = 0;
    p.addListener(() => n++);
    p.move(PanelId.runner, PanelSide.left);
    expect(n, 1);
    expect([p.front(PanelSide.left), p.front(PanelSide.right)], [PanelId.runner, PanelId.git]);
    expect(p.openOn(PanelSide.left), [PanelId.runner, PanelId.explorer]);
    p
      ..move(PanelId.runner, PanelSide.left) // 이미 거기
      ..move(PanelId.git, PanelSide.center) // 가운데에는 못 둔다
      ..move(PanelId.terminal, PanelSide.left); // 가운데에서 못 옮긴다
    expect(n, 1);
    p.move(PanelId.notices, PanelSide.left); // 꺼진 것을 옮겨도 켜지지 않는다
    expect(p.isOpen(PanelId.notices), isFalse);
    final prefs = await SharedPreferences.getInstance();
    final again = PanelLayout(prefs);
    expect([for (final id in PanelId.values) if (again.sideOf(id) == PanelSide.left) id], [PanelId.runner, PanelId.explorer, PanelId.notices]);
    again.resetPlaces();
    expect([again.isDefaultPlaces, prefs.containsKey(PanelLayout.leftKey)], [true, false]);
  });

  test('모두 오른쪽에 둔 배치도 기억하고, 이상한 저장값은 무시한다', () async {
    final p = await _layout();
    p.move(PanelId.explorer, PanelSide.right);
    expect(PanelLayout(await SharedPreferences.getInstance()).sideOf(PanelId.explorer), PanelSide.right);
    final odd = await _layout({'panel_left': <String>['terminal', 'nope', 'git']});
    expect([odd.sideOf(PanelId.terminal), odd.sideOf(PanelId.git)], [PanelSide.center, PanelSide.left]);
  });

  test('켠 것이 하나뿐이면 옮기지 않는다', () async {
    final p = await _layout();
    expect(p.canMove(PanelId.git), isFalse);
    p.show(PanelId.terminal);
    expect([p.canMove(PanelId.git), p.canMove(PanelId.terminal)], [true, false]);
  });

  test('양쪽이 넓은 패널이면 더 넓은 창. 탐색기가 다른 것과 탭이면 넓은 폭을 쓴다', () async {
    final p = await _layout();
    p
      ..show(PanelId.runner)
      ..move(PanelId.runner, PanelSide.left);
    expect(p.windowMode, WindowMode.pairWide);
    p.show(PanelId.explorer);
    expect([p.front(PanelSide.left), p.columnOf(PanelSide.left)], [PanelId.explorer, PanelColumn.left]);
    p.show(PanelId.editor);
    expect(p.windowMode, WindowMode.expandedWide);
    p.close(PanelId.runner);
    expect([p.windowMode, p.columnOf(PanelSide.left)], [WindowMode.expanded, PanelColumn.explorer]);
  });

  test('창이 바뀔 때 그대로 남는 패널 쪽을 고정한다', () async {
    PanelPlaces at({PanelColumn? l, bool c = false, PanelColumn? r}) => (left: l, center: c, right: r);
    const ex = PanelColumn.explorer, left = PanelColumn.left, right = PanelColumn.right;
    for (final (from, to, fixLeft) in [
      (at(r: right), at(r: right, c: true), false), // 오른쪽 Git 을 보다가 에디터
      (at(r: right), at(r: right, l: ex), false),
      (at(l: ex), at(l: ex, c: true), true), // 왼쪽 패널만 보다가 에디터
      (at(l: left), at(l: left, r: right), true),
      (at(l: ex, r: right), at(l: left, r: right), false), // 왼쪽이 넓어진다
      (at(l: left, r: ex), at(l: left, r: right), true), // 오른쪽이 넓어진다
      (at(c: true, l: left), at(c: true, l: left, r: right), true),
      (at(c: true, l: ex, r: right), at(c: true, l: left, r: right), false),
      (at(c: true), noPlaces, false),
      (noPlaces, at(r: right, c: true), false), // 저장소를 연다
      (noPlaces, at(l: ex, c: true), true),
    ]) {
      expect(fixesLeftEdge(from, to), fixLeft, reason: '$from → $to');
      expect(fixesLeftEdge(to, from), fixLeft, reason: '되돌릴 때 $to → $from');
    }
    final p = await _layout();
    expect(p.places, at(r: right));
    p
      ..show(PanelId.explorer)
      ..show(PanelId.terminal);
    expect(p.places, at(l: ex, c: true, r: right));
  });

  test('사이드바 위치: 기본은 왼쪽, 바꾸면 한 번 알리고 저장하며, 이상한 값은 왼쪽', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final panels = PanelLayout(prefs);
    expect(panels.sidebarSide, SidebarSide.left);
    var notified = 0;
    panels
      ..addListener(() => notified++)
      ..setSidebarSide(SidebarSide.right)
      ..setSidebarSide(SidebarSide.right);
    expect(notified, 1);
    expect(PanelLayout(prefs).sidebarSide, SidebarSide.right);
    await prefs.setString(PanelLayout.sidebarSideKey, 'top');
    expect(PanelLayout(prefs).sidebarSide, SidebarSide.left);
  });
}

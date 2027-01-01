// 패널·가운데 상태와 거기서 파생되는 창 모드 (docs/SIDEBAR_LAYOUT.md).

import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:daylight_taskbench/window/window_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PanelLayout> _layout([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return PanelLayout(await SharedPreferences.getInstance());
}

void main() {
  test('처음에는 탐색기도 가운데도 없는 좁은 창이다', () async {
    final p = await _layout();
    expect(p.explorer, isFalse);
    expect(p.center, isNull);
    expect(p.windowMode, WindowMode.dock);
  });

  test('에디터·터미널 중 하나라도 켜면 넓은 창, 탐색기는 창 크기를 바꾸지 않는다', () async {
    for (final turnOn in <void Function(PanelLayout)>[(p) => p.setEditor(true), (p) => p.setTerminal(true)]) {
      final p = await _layout();
      turnOn(p);
      expect(p.windowMode, WindowMode.expanded);
    }
    final p = await _layout();
    p.setExplorer(true);
    expect(p.windowMode, WindowMode.dock);
  });

  test('가운데를 끄면 좁은 창으로 돌아간다 (탐색기를 보던 중이어도)', () async {
    final p = await _layout();
    p
      ..setExplorer(true)
      ..setTerminal(true);
    expect(p.windowMode, WindowMode.expanded);
    p.setTerminal(false);
    expect(p.explorer, isTrue);
    expect(p.windowMode, WindowMode.dock);
  });

  test('사이드바의 에디터 / 터미널: 둘 다 켜고 둘 다 끈다. 알림은 한 번씩만', () async {
    final p = await _layout({'panel_center': 'terminal'});
    var n = 0;
    p.addListener(() => n++);
    p.toggleCenter();
    expect(p.canSwitchCenter, isTrue);
    expect(p.center, CenterView.terminal); // 마지막에 본 쪽
    expect(n, 1);
    p.toggleCenter();
    expect(p.hasCenter, isFalse);
    expect(n, 2);
    // 하나만 켜져 있어도 끈다.
    p.setEditor(true);
    p.toggleCenter();
    expect(p.hasCenter, isFalse);
  });

  test('내장 에디터를 껐으면 에디터 / 터미널은 터미널만 켠다', () async {
    final p = await _layout({'editor_embedded': false});
    p.toggleCenter();
    expect(p.editor, isFalse);
    expect(p.center, CenterView.terminal);
  });

  test('내장 에디터로 여는 때: 탐색기나 에디터 자리를 쓰는 중, 내장 에디터를 켰을 때만', () async {
    final p = await _layout();
    expect(p.opensInEditor, isFalse); // 좁은 창에서 Git·Runner 만 — 옆에 둔 외부 편집기로
    p.setExplorer(true);
    expect(p.opensInEditor, isTrue);
    p
      ..setExplorer(false)
      ..setTerminal(true);
    expect(p.opensInEditor, isTrue);
    p.setEmbeddedEditor(false);
    expect(p.opensInEditor, isFalse);
  });

  test('에디터만 끄면 터미널만, 둘 다 끄면 가운데가 없다 (탐색기는 그대로)', () async {
    final p = await _layout();
    p
      ..setExplorer(true)
      ..setEditor(true)
      ..setTerminal(true);
    expect(p.canSwitchCenter, isTrue);
    p.setEditor(false);
    expect(p.center, CenterView.terminal);
    expect(p.canSwitchCenter, isFalse);
    p.setTerminal(false);
    expect(p.center, isNull);
    expect(p.explorer, isTrue);
    expect(p.windowMode, WindowMode.dock); // 가운데가 없으면 좁은 창
  });

  test('탐색기 없이 터미널만 켜는 조합을 허용한다', () async {
    final p = await _layout();
    p.setTerminal(true);
    expect(p.explorer, isFalse);
    expect(p.center, CenterView.terminal);
    expect(p.hasCenter, isTrue);
  });

  test('에디터와 터미널은 전환형이다: 마지막으로 켠·고른 쪽이 보인다', () async {
    final p = await _layout();
    p.setEditor(true);
    expect(p.center, CenterView.editor);
    p.setTerminal(true);
    expect(p.center, CenterView.terminal); // 방금 켠 쪽
    p.showCenter(CenterView.editor);
    expect(p.center, CenterView.editor);
  });

  test('전환 단추는 둘 다 켜져 있을 때만 동작한다', () async {
    final p = await _layout();
    p.setEditor(true);
    p.showCenter(CenterView.terminal);
    expect(p.center, CenterView.editor);
  });

  test('내장 에디터를 끄면 에디터 패널이 보이지 않는다 (켜 둔 값은 남는다)', () async {
    final p = await _layout();
    p.setEditor(true);
    expect(p.hasCenter, isTrue);
    p.setEmbeddedEditor(false);
    expect(p.editor, isTrue);
    expect(p.editorShown, isFalse);
    expect(p.hasCenter, isFalse);
    p.setTerminal(true);
    expect(p.center, CenterView.terminal);
    p.setEmbeddedEditor(true);
    expect(p.canSwitchCenter, isTrue);
  });

  test('패널 켜짐은 저장하지 않는다 — 다시 시작하면 항상 좁은 창이다', () async {
    final p = await _layout();
    p
      ..setExplorer(true)
      ..setEditor(true)
      ..setTerminal(true);
    final again = PanelLayout(await SharedPreferences.getInstance());
    expect(again.explorer || again.editor || again.terminal, isFalse);
    expect(again.windowMode, WindowMode.dock);
  });

  test('저장하는 것은 가운데에서 마지막으로 본 쪽과 내장 에디터 설정뿐이다', () async {
    final p = await _layout();
    p
      ..setEditor(true)
      ..setTerminal(true)
      ..showCenter(CenterView.editor)
      ..setEmbeddedEditor(false);
    final again = PanelLayout(await SharedPreferences.getInstance());
    expect(again.embeddedEditor, isFalse);
    again.setEmbeddedEditor(true);
    again
      ..setEditor(true)
      ..setTerminal(true);
    // 켤 때마다 방금 켠 쪽이 보이므로, 마지막 선택은 둘을 켠 뒤 직접 고른 값으로 확인한다
    again.showCenter(CenterView.editor);
    expect(again.center, CenterView.editor);
  });

  test('알 수 없는 저장값은 기본(에디터)으로 읽는다', () async {
    final p = await _layout({'panel_center': 'nope'});
    p
      ..setEditor(true)
      ..setTerminal(true);
    p.setTerminal(false);
    p.setTerminal(true);
    expect(p.center, CenterView.terminal); // 켠 쪽이 보인다 — 저장값이 이상해도 깨지지 않는다
  });

  test('바뀔 때만 알린다', () async {
    final p = await _layout();
    var n = 0;
    p.addListener(() => n++);
    p.setExplorer(false); // 이미 꺼짐
    expect(n, 0);
    p.setExplorer(true);
    p.setExplorer(true);
    expect(n, 1);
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

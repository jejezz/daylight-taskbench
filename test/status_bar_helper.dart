// 상태 막대만 띄우는 테스트 도우미.

import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/problems/problems_controller.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:daylight_taskbench/ui/shell/status_bar.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'terminal/helpers/fake_pty.dart';
import 'terminal/helpers/fake_shell_finder.dart';

Future<StatusBar> makeStatusBar(Workspace ws) async => StatusBar(
  workspace: ws,
  docks: const [],
  panels: PanelLayout(await SharedPreferences.getInstance()),
  editor: EditorController(),
  problems: ProblemsController(log: ws.runner.log, basesOf: () => const []),
  terminals: fakeTerminals(FakePtyFactory()),
  onBranches: () {},
  onSelectDock: (_) {},
  onProblems: () {},
);

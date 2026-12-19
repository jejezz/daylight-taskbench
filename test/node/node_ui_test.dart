// Node 칸 화면: 최소 창(380)에서 넘치지 않고, 고른 동작이 명령 미리보기에 그대로 보이며, 칸의 상태(mood·summary)가 맞다.

import 'dart:convert';
import 'dart:io';

import 'package:daylight_taskbench/core/ui/action_picker.dart';
import 'package:daylight_taskbench/docks/node/node_dock.dart';
import 'package:daylight_taskbench/docks/node/detect/node_project.dart';
import 'package:daylight_taskbench/docks/node/run/node_controller.dart';
import 'package:daylight_taskbench/docks/node/run/node_plan.dart';
import 'package:daylight_taskbench/docks/node/ui/node_dock_body.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/theme/taskbench_style.dart';
import 'package:daylight_taskbench/workspace/git_state.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_support.dart';

class _FakeDiagnostics implements NodeDiagnosticsService {
  @override
  Future<String?> nodeVersion() async => 'v20.11.0';

  @override
  Future<String?> managerVersion(PackageManager pm) async => '10.2.0';

  @override
  bool electronRunAsNodeSet() => false;
}

void main() {
  late Directory dir;

  setUp(() async => dir = await tempDir('nodeui'));
  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    dir.deleteSync(recursive: true);
  });

  void write(String rel, String text) => (File('${dir.path}/$rel')..createSync(recursive: true)).writeAsStringSync(text);

  Future<(NodeDock, Workspace)> pump(WidgetTester tester, {Locale locale = const Locale('en'), bool withModules = true}) async {
    tester.view.physicalSize = const Size(380, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    write(
      'package.json',
      jsonEncode({
        'name': 'shell-app',
        'version': '0.3.0',
        'scripts': {
          'start': 'electron .',
          'build': 'tsc',
          'dist': 'electron-builder',
          'test': 'vitest',
          'lint': 'eslint .',
          'tools': 'node scripts/tools.js',
        },
        'devDependencies': {'electron': '^30'},
      }),
    );
    write('package-lock.json', '{}');
    if (withModules) {
      Directory('${dir.path}/node_modules/electron/dist').createSync(recursive: true);
      File('${dir.path}/package-lock.json').setLastModifiedSync(DateTime.now().subtract(const Duration(days: 1)));
    }
    late NodeDock dock;
    late Workspace ws;
    await tester.runAsync(() async {
      ws = await makeWorkspace();
      ws.attachForTest(FakeGitStateSource(GitState(root: dir.path, branch: 'main', sha: '1')), selectedDir: dir.path);
      dock = NodeDock(controller: NodeController(runner: ws.runner, prefs: ws.prefs, diagnosticsService: _FakeDiagnostics()))..attach(ws);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: NodeDockBody(dock: dock, workspace: ws)),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    addTearDown(() {
      dock.detach(ws);
      dock.dispose();
      ws.dispose();
    });
    return (dock, ws);
  }

  for (final locale in const [Locale('en'), Locale('ko')]) {
    testWidgets('380px 에서 넘치지 않고 실행 명령이 그대로 보인다 (${locale.languageCode})', (tester) async {
      await pump(tester, locale: locale);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('npm run start', findRichText: true), findsOneWidget);
      expect(find.textContaining('NO_COLOR=1', findRichText: true), findsOneWidget);
      expect(find.textContaining('ELECTRON_RUN_AS_NODE', findRichText: true), findsOneWidget, reason: 'Electron 이면 뺀 환경 변수를 알린다');
    });
  }

  testWidgets('역할 단추는 있는 스크립트만 (패키징은 Electron), 누르면 명령이 바뀐다', (tester) async {
    await pump(tester);
    final picker = find.byType(ActionPicker<String>);
    final labels = [for (final c in tester.widget<ActionPicker<String>>(picker).choices) c.label];
    expect(labels, ['Run', 'Build', 'Package', 'Test', 'Check', 'Install']);
    await tester.tap(find.descendant(of: picker, matching: find.text('Package')));
    await tester.pump();
    expect(find.textContaining('npm run dist', findRichText: true), findsOneWidget);
    await tester.tap(find.descendant(of: picker, matching: find.text('Install')));
    await tester.pump();
    expect(find.textContaining('npm ci', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('스크립트 목록에서 역할이 없는 스크립트도 골라 명령으로 볼 수 있다', (tester) async {
    final (dock, _) = await pump(tester);
    await tester.tap(find.textContaining('Scripts (6)'));
    await tester.pumpAndSettle();
    expect(find.text('tools'), findsOneWidget);
    await tester.tap(find.text('tools'));
    await tester.pump();
    expect(dock.controller!.target, 'tools');
    expect(find.textContaining('npm run tools', findRichText: true), findsOneWidget);
    // 역할이 없으니 켜진 동작 단추는 없고, 다시 동작을 누르면 그 동작으로 돌아온다.
    final buttons = find.byType(SegmentedButton<String>);
    expect(tester.widget<SegmentedButton<String>>(buttons).selected, isEmpty);
    await tester.tap(find.descendant(of: buttons, matching: find.text('Build')));
    await tester.pump();
    expect(dock.controller!.target, 'build');
    expect(tester.widget<SegmentedButton<String>>(buttons).selected, {'build'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('추가 인자는 npm 에서 -- 뒤에 붙고 미리보기에 그대로 보인다', (tester) async {
    final (dock, _) = await pump(tester);
    dock.controller!.setOptions(const NodeOptions(extraArgs: '--port 4000'));
    await tester.pump();
    expect(find.textContaining('npm run start -- --port 4000', findRichText: true), findsOneWidget);
  });

  testWidgets('node_modules 가 없으면 접힌 제목이 설치 필요를 알리고 칸은 경고색이다', (tester) async {
    final (dock, ws) = await pump(tester, withModules: false);
    expect(find.textContaining('Dependencies need to be installed'), findsOneWidget);
    expect(dock.mood(ws), TaskbenchMood.warning);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(body: Builder(builder: (context) => dock.summary(context, ws))),
    ));
    expect(find.text('install needed'), findsOneWidget);
  });

  testWidgets('평소 접힌 제목은 `스크립트 · 매니저`, 모양은 칸 계약을 지킨다', (tester) async {
    final (dock, ws) = await pump(tester);
    expect(dock.appliesTo(ws), true);
    expect(dock.isRunner, true);
    expect(dock.id, 'node');
    expect(dock.mood(ws), TaskbenchMood.idle);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(body: Builder(builder: (context) => dock.summary(context, ws))),
    ));
    expect(find.text('start · npm'), findsOneWidget);
  });

  testWidgets('환경 점검 결과가 점검 탭에 한 줄씩 보인다', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Doctor'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final body = tester.widget<NodeDockBody>(find.byType(NodeDockBody));
      await body.dock.controller!.runDiagnostics();
    });
    await tester.pump();
    expect(find.textContaining('Node 20.11.0'), findsOneWidget);
    expect(find.textContaining('npm 10.2.0'), findsOneWidget);
    expect(find.textContaining('node_modules is up to date'), findsOneWidget);
  });

  testWidgets('저장해 둔 스크립트가 사라지면 기본으로 돌리고 한 번 알린다', (tester) async {
    final (dock, ws) = await pump(tester);
    final c = dock.controller!;
    c.selectTarget('lint');
    await ws.prefs.setString('node.action:${dir.path}', 'gone');
    c.setProject(null);
    await tester.runAsync(() async => c.setProject(await NodeProject.read(dir.path)));
    await tester.pump();
    expect(c.target, 'start');
    expect(c.droppedTarget, 'gone');
    expect(find.textContaining('“gone”'), findsOneWidget);
  });
}

// 언어 서버 설치 점검과 설정의 "언어 서버" 칸: 판에 맞는 설치 명령, 터미널에서 실행, 다시 확인, 도구 줄에서 열기.

import 'dart:io';

import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/editor/editor_host.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/lsp/known_servers.dart';
import 'package:daylight_taskbench/lsp/language_server_spec.dart';
import 'package:daylight_taskbench/lsp/lsp_manager.dart';
import 'package:daylight_taskbench/lsp/server_setup.dart';
import 'package:daylight_taskbench/settings/settings_dialog.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 실행 이름 → (경로, --version 출력).
SetupProbe _probe(Map<String, (String, String)> tools, {String root = '/r'}) => SetupProbe(
  root: root,
  locate: (n) => tools[n]?.$1,
  output: (cmd) async {
    for (final t in tools.values) {
      if (t.$1 == cmd.first) return t.$2;
    }
    return null;
  },
);

void _expect(ServerSetup r, {required bool ready, String? command, required List<SetupHint> hints}) {
  expect(r.ready, ready);
  expect(r.command, command);
  expect(r.hints, hints);
}

void main() {
  group('점검', () {
    test('C#: .NET 이 없으면 먼저 설치, SDK 판에 맞춰 csharp-ls 판을 고정, 있으면 준비됨', () async {
      var r = await checkCsharpServer(_probe({}));
      _expect(r, ready: false, command: null, hints: [SetupHint.needDotnet]);

      r = await checkCsharpServer(_probe({'dotnet': ('/d/dotnet', '10.0.403\n')}));
      expect(r.command, 'dotnet tool install --global csharp-ls --version 0.28.0');
      expect(r.hints, [SetupHint.csharpPinned, SetupHint.dotnetPathWarning]);
      expect(r.tools.first.version, '10.0.403');

      r = await checkCsharpServer(_probe({'dotnet': ('/d/dotnet', '11.0.100')}));
      expect(r.command, 'dotnet tool install --global csharp-ls');
      expect(r.hints, [SetupHint.dotnetPathWarning]);
      expect((await checkCsharpServer(_probe({'dotnet': ('/d/dotnet', '9.0.1')}))).command, endsWith('--version 0.20.0'));
      expect((await checkCsharpServer(_probe({'dotnet': ('/d/dotnet', '8.0.1')}))).command, endsWith('--version 0.16.0'));

      r = await checkCsharpServer(_probe({'dotnet': ('/d/dotnet', '7.0.1')}));
      _expect(r, ready: false, hints: [SetupHint.dotnetTooOld]);
      expect(r.arg, '7');

      r = await checkCsharpServer(_probe({
        'dotnet': ('/d/dotnet', '10.0.403'),
        'csharp-ls': ('/h/.dotnet/tools/csharp-ls', 'csharp-ls, 0.28.0 (Klebiškis)+72671fc'),
      }));
      expect((r.ready, r.command), (true, null));
      expect(r.tools.last.version, '0.28.0');
    });

    test('Dart: dart 가 없으면 Flutter 안내(명령 없음)', () async {
      final missing = await checkDartServer(_probe({}));
      _expect(missing, ready: false, command: null, hints: [SetupHint.dartWithFlutter]);
      final ok = await checkDartServer(_probe({'dart': ('/f/bin/dart', 'Dart SDK version: 3.11.0 (stable)')}));
      expect((ok.ready, ok.tools.single.version), (true, '3.11.0'));
    });

    group('TypeScript', () {
      late Directory dir;
      late String root;
      setUp(() {
        dir = Directory.systemTemp.createTempSync('ts_setup_');
        root = dir.resolveSymbolicLinksSync();
      });
      tearDown(() => dir.deleteSync(recursive: true));
      String tscOf(String version) {
        File('$root/g/typescript/package.json')
          ..createSync(recursive: true)
          ..writeAsStringSync('{"version":"$version"}');
        return (File('$root/g/typescript/bin/tsc')..createSync(recursive: true)).path;
      }

      test('Node 가 없으면 먼저 설치, typescript 가 없으면 npm install typescript', () async {
        var r = await checkTypescriptServer(_probe({}, root: root));
        _expect(r, ready: false, command: null, hints: [SetupHint.needNode]);
        r = await checkTypescriptServer(_probe({'node': ('/n/node', 'v22.1.0')}, root: root));
        expect(r.command, 'npm install --global typescript');
        expect(r.tools.first.version, '22.1.0');
      });

      test('TypeScript 7 이면 준비됨 (typescript-language-server 는 필요 없음)', () async {
        final tsc = tscOf('7.1.2');
        final r = await checkTypescriptServer(_probe({'node': ('/n/node', 'v22'), 'tsc': (tsc, 'Version 7.1.2')}, root: root));
        _expect(r, ready: true, hints: [SetupHint.tsNative]);
        expect(r.tools[1].version, '7.1.2');
        expect(r.tools.last.optional, isTrue);
      });

      test('TypeScript 5 에 서버가 없으면 typescript-language-server 를 설치하라고', () async {
        final tsc = tscOf('5.9.3');
        final r = await checkTypescriptServer(_probe({'node': ('/n/node', 'v22'), 'tsc': (tsc, 'Version 5.9.3')}, root: root));
        _expect(r, ready: false, command: 'npm install --global typescript-language-server', hints: [SetupHint.tsNeedsServer]);
        expect(r.tools.last.optional, isFalse);
      });
    });
  });

  group('화면', () {
    const spec = LanguageServerSpec(id: 'csharp', label: 'C#', languageIdByExtension: {'.cs': 'csharp'}, command: ['csharp-ls']);

    Future<(LanguageServerSetup, List<String>, List<String>)> pump(WidgetTester tester, {bool ready = false}) async {
      tester.view.physicalSize = const Size(900, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ran = <String>[];
      final events = <String>[];
      final lsp = LspManager(specsOf: () => [spec], rootOf: () => '/r', connect: (s, r) async => throw LspServerMissing('csharp-ls'));
      addTearDown(lsp.dispose);
      var installed = ready;
      final setup = LanguageServerSetup(
        lsp: lsp,
        probe: () => _probe({}),
        check: (s, p) async {
          events.add('check');
          return installed
              ? const ServerSetup(tools: [SetupTool('csharp-ls', 'csharp-ls', path: '/x/csharp-ls', version: '0.28.0')], ready: true)
              : const ServerSetup(
                  tools: [SetupTool('dotnet', 'dotnet (.NET SDK)', path: '/d/dotnet', version: '10.0.403'), SetupTool('csharp-ls', 'csharp-ls')],
                  ready: false,
                  command: 'dotnet tool install --global csharp-ls --version 0.28.0',
                  hints: [SetupHint.csharpPinned],
                  arg: '10',
                );
        },
        runInTerminal: (c) async {
          ran.add(c);
          installed = true;
          return true;
        },
        restart: () async => events.add('restart'),
      );
      addTearDown(setup.dispose);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: LanguageServerSetupScope(
          setup: setup,
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showSettingsDialog(context, initial: SettingsSection.languageServers),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      return (setup, ran, events);
    }

    testWidgets('부른 자리의 점검을 창으로 가져가 언어 서버 칸을 열고, 맞는 명령·안내를 보인다', (tester) async {
      await pump(tester);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('언어 서버'), findsWidgets);
      expect(find.byKey(const ValueKey('lspSetup-csharp')), findsOneWidget);
      expect(find.text('설치 필요'), findsOneWidget);
      expect(find.text('dotnet tool install --global csharp-ls --version 0.28.0'), findsOneWidget);
      expect(find.textContaining('.NET 10 SDK에서 도는 마지막 판'), findsOneWidget);
      expect(find.text('없음'), findsOneWidget);
      expect(find.textContaining('10.0.403'), findsOneWidget);
    });

    testWidgets('터미널에서 실행하면 명령을 넘기고 창을 닫는다, 다시 확인은 서버를 다시 띄우고 점검한다', (tester) async {
      final (setup, ran, events) = await pump(tester);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('설치 (터미널에서 실행)'));
      await tester.pumpAndSettle();
      expect(ran, ['dotnet tool install --global csharp-ls --version 0.28.0']);
      expect(find.byKey(const ValueKey('lspSetup-csharp')), findsNothing, reason: '터미널이 보이게 창을 닫는다');

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      events.clear();
      await tester.tap(find.byKey(const ValueKey('lspRecheck')));
      await tester.pumpAndSettle();
      expect(events, ['restart', 'check']);
      expect(find.text('쓸 수 있음'), findsOneWidget);
      expect(find.text('설치 (터미널에서 실행)'), findsNothing);
    });

  });

  testWidgets('서버가 없으면 도구 줄의 상태를 눌러 설치 안내를 연다', (tester) async {
    tester.view.physicalSize = const Size(900, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('lsp_help_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/Program.cs')..writeAsStringSync('class A {}\n');
    final lsp = LspManager(
      specsOf: () => [csharpLanguageServer],
      rootOf: () => dir.path,
      connect: (s, r) async => throw LspServerMissing('csharp-ls'),
    );
    var help = 0;
    final c = EditorController(rootOf: () => dir.path, lsp: lsp)..onLspHelp = () => help++;
    addTearDown(() {
      c.dispose();
      lsp.dispose();
    });
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: EditorHost(controller: c)),
    ));
    await tester.runAsync(() => c.openFile(file.path));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('C# 서버 없음'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lspStatus')));
    await tester.pump();
    expect(help, 1);
  });
}

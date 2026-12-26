import 'dart:async';
import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/branch_dock.dart';
import 'package:daylight_taskbench/docks/branch/repo/environment.dart';
import 'package:daylight_taskbench/docks/branch/ui/onboarding.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/settings/app_settings.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:daylight_taskbench/ui/shell/taskbench_shell.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _list = '[{"nameWithOwner":"me/alpha","isPrivate":true},{"nameWithOwner":"me/beta"}]';

class _FakeRunner extends CommandRunner {
  _FakeRunner(this.answer) : super(log: CommandLog(), path: '');

  FutureOr<CommandResult> Function(List<String> args, RunHandle? handle) answer;
  final calls = <List<String>>[];

  @override
  Future<CommandResult> run(
    List<String> args, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool quiet = false,
    String? stdin,
    RunHandle? handle,
    RunHandle? cancel,
    bool keepStdinOpen = false,
    void Function(String chunk)? onOutput,
  }) async {
    calls.add(args);
    return answer(args, handle);
  }
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('clone_sheet'));
  tearDown(() => tmp.deleteSync(recursive: true));

  /// 시작 화면처럼 `ServicesScope` 없이 연다.
  Future<List<String?>> open(WidgetTester tester, CommandRunner runner, {Locale locale = const Locale('ko'), double width = 380}) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final results = <String?>[];
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(await showCloneSheet(context, runner: runner, pickFolder: () async => tmp.path)),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return results;
  }

  Finder confirm() => find.widgetWithText(FilledButton, '복제하고 열기');

  testWidgets('목록을 불러와 검색으로 거르고, 상위 폴더 안에 새 폴더로 복제한다', (tester) async {
    final runner = _FakeRunner((args, _) => CommandResult(0, args[2] == 'list' ? _list : '', ''));
    final results = await open(tester, runner);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('me/alpha'), findsOneWidget);
    expect(find.textContaining('미리 만들 필요는 없습니다'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'BETA');
    await tester.pump();
    expect(find.text('me/alpha'), findsNothing);
    await tester.tap(find.text('me/beta'));
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm()).onPressed, isNull);
    await tester.tap(find.text('폴더 고르기'));
    await tester.pump();

    final target = '${tmp.path}${Platform.pathSeparator}beta';
    expect(find.text('새로 만들 폴더: $target'), findsOneWidget);
    await tester.ensureVisible(confirm());
    await tester.tap(confirm());
    await tester.pumpAndSettle();
    expect(runner.calls.last, ['gh', 'repo', 'clone', 'me/beta', target]);
    expect(results, [target]);
  });

  testWidgets('같은 이름의 폴더가 있으면 막고, 복제 실패는 시트 안에 보인다', (tester) async {
    Directory('${tmp.path}/alpha').createSync();
    final runner = _FakeRunner((args, _) => args[2] == 'list' ? const CommandResult(0, _list, '') : const CommandResult(1, '', 'no access'));
    await open(tester, runner);
    await tester.tap(find.text('폴더 고르기'));
    await tester.tap(find.text('me/alpha'));
    await tester.pump();
    expect(find.textContaining('이미 있습니다'), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm()).onPressed, isNull);

    await tester.tap(find.text('me/beta'));
    await tester.pump();
    await tester.ensureVisible(confirm());
    await tester.tap(confirm());
    await tester.pumpAndSettle();
    expect(find.text('no access'), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm()).onPressed, isNotNull);
  });

  testWidgets('목록 실패는 이유와 다시 불러오기를 보인다', (tester) async {
    final runner = _FakeRunner((_, _) => const CommandResult(1, '', 'bad credentials'));
    await open(tester, runner);
    expect(find.text('bad credentials'), findsOneWidget);
    runner.answer = (_, _) => const CommandResult(0, _list, '');
    await tester.tap(find.text('다시 불러오기'));
    await tester.pumpAndSettle();
    expect(find.text('me/alpha'), findsOneWidget);
  });

  testWidgets('gh가 돌아오지 않으면 30초 뒤에 멈추고 실패로 보인다', (tester) async {
    late RunHandle handle;
    final done = Completer<CommandResult>();
    await open(tester, _FakeRunner((_, h) {
      handle = h!;
      return done.future;
    }));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 31));
    expect(handle.cancelled, isTrue);
    done.complete(const CommandResult(-15, '', ''));
    await tester.pumpAndSettle();
    expect(find.text('저장소 목록을 불러오지 못했습니다'), findsOneWidget);
  });

  testWidgets('영어에서도 넘치지 않는다', (tester) async {
    await open(tester, _FakeRunner((_, _) => const CommandResult(0, _list, '')), locale: const Locale('en'), width: 440);
    expect(find.text('Choose folder'), findsOneWidget);
    // 테스트 글꼴은 글자가 정사각형이라 실제 글꼴보다 두 배쯤 넓다. 그래서 기본 창 폭(440)으로 본다.
    expect(tester.takeException(), isNull);
  });

  testWidgets('시작 화면의 단추로 열어도 목록이 나온다 (Branch 칸의 ServicesScope 밖)', (tester) async {
    tester.view.physicalSize = const Size(440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ws = Workspace(runner: _FakeRunner((args, _) => CommandResult(0, args.contains('list') ? _list : '', '')), prefs: prefs);
    await tester.pumpWidget(AppSettingsScope(
      settings: await AppSettings.load(),
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TaskbenchShell(workspace: ws, docks: [BranchDock()], onAbout: () {}, panels: PanelLayout(prefs)),
      ),
    ));
    await tester.pumpAndSettle();
    ws.environment = const EnvironmentStatus(gitVersion: '2.45.0', ghVersion: '2.81.0', ghLogins: {'github.com': 'me'}, checked: true);
    ws.notifyListeners();
    await tester.pumpAndSettle();
    await tester.tap(find.text('GitHub에서 복제'));
    await tester.pumpAndSettle();
    expect(find.text('me/alpha'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

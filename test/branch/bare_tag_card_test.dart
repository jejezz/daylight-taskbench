// 태그는 있는데 릴리스가 없을 때 릴리스 탭 카드: 비공개는 이 컴퓨터에서, 공개는 CI로 낸다.

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/release/repo_release_info.dart';
import 'package:daylight_taskbench/docks/branch/repo/environment.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:daylight_taskbench/docks/branch/ui/repo_scope.dart';
import 'package:daylight_taskbench/docks/branch/ui/tabs/os_package_ui.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../os_screen.dart';

/// gh만 가짜로 답한다. git은 진짜를 쓴다.
class _FakeGh extends CommandRunner {
  _FakeGh() : super(log: CommandLog(), path: Platform.environment['PATH'] ?? '');

  String visibility = 'PRIVATE';
  String releases = '[]';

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
    if (args.first != 'gh') {
      return super.run(
        args,
        workingDirectory: workingDirectory,
        environment: environment,
        quiet: quiet,
        stdin: stdin,
        handle: handle,
        cancel: cancel,
        keepStdinOpen: keepStdinOpen,
        onOutput: onOutput,
      );
    }
    final out = switch ((args[1], args[2])) {
      ('release', 'list') => releases,
      ('repo', 'view') => '{"visibility":"$visibility"}',
      ('run', 'list') => '[]',
      _ => '',
    };
    return CommandResult(out.isEmpty ? 1 : 0, out, '');
  }
}

void main() {
  late Directory tmp;
  late RepoController repo;
  late _FakeGh gh;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('bare_tag');
    await Process.run('git', ['init', '-q', '-b', 'main'], workingDirectory: tmp.path);
    await Process.run('git', ['remote', 'add', 'origin', 'https://github.com/o/r.git'], workingDirectory: tmp.path);
    File('${tmp.path}/$packageScript')
      ..createSync(recursive: true)
      ..writeAsStringSync('#!/usr/bin/env bash');
    File('${tmp.path}/.github/workflows/release.yml')
      ..createSync(recursive: true)
      ..writeAsStringSync('on:\n  workflow_dispatch:\n    inputs:\n      publish:\n        type: boolean\n');
    gh = _FakeGh();
    repo = (await RepoController.open(gh, tmp.path)).$1!;
  });

  tearDown(() {
    repo.dispose();
    deleteTemp(tmp);
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: RepoScope(
          repo: repo,
          environment: const EnvironmentStatus(checked: true),
          child: AddOsPackageCard(repo: repo, latestTag: 'v0.4.0'),
        ),
      ),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
  }

  testWidgets('private: upload this computer\'s package', (tester) async {
    await pump(tester);
    expect(find.textContaining('v0.4.0'), findsOneWidget);
    expect(find.textContaining('패키지 올리기'), findsOneWidget);
    expect(find.byIcon(Icons.rocket_launch_rounded), findsNothing);
  });

  testWidgets('public with a publish workflow: start CI', (tester) async {
    gh.visibility = 'PUBLIC';
    await pump(tester);
    expect(find.textContaining('v0.4.0'), findsOneWidget);
    expect(find.byIcon(Icons.rocket_launch_rounded), findsOneWidget);
    expect(find.textContaining('패키지 올리기'), findsNothing);
  });
}

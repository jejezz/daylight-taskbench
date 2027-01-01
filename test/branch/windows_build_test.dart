// 비공개 저장소의 Windows 빌드 (windows_build.dart, windows_build_card.dart). git은 진짜, gh만 가짜다.

import 'dart:convert';
import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/github/models.dart';
import 'package:daylight_taskbench/docks/branch/release/windows_build.dart';
import 'package:daylight_taskbench/docks/branch/repo/environment.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:daylight_taskbench/docks/branch/ui/repo_scope.dart';
import 'package:daylight_taskbench/docks/branch/ui/windows_build_card.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../os_screen.dart';

class _FakeGh extends CommandRunner {
  _FakeGh() : super(log: CommandLog(), path: Platform.environment['PATH'] ?? '');

  String visibility = 'PRIVATE';
  Map<String, Object?>? run_;
  Map<String, Object?>? release;
  String installer = 'App-1.0.0-windows-x64-setup.exe';
  String? oldSums;
  bool sumsFail = false;

  final gh = <List<String>>[];

  /// 릴리스에 올린 파일: 이름 → 내용.
  final uploaded = <String, String>{};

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
    if (args.join(' ') == 'git remote -v') {
      const url = 'https://github.com/example/demo.git';
      return const CommandResult(0, 'origin\t$url (fetch)\norigin\t$url (push)\n', '');
    }
    if (args.first != 'gh') {
      return super.run(args,
          workingDirectory: workingDirectory,
          environment: environment,
          quiet: quiet,
          stdin: stdin,
          handle: handle,
          cancel: cancel,
          keepStdinOpen: keepStdinOpen,
          onOutput: onOutput);
    }
    gh.add(args);
    String after(String flag) => args[args.indexOf(flag) + 1];
    CommandResult json(Object? v) => v == null ? const CommandResult(1, '', 'not found') : CommandResult(0, jsonEncode(v), '');
    switch ((args[1], args[2])) {
      case ('repo', 'view'):
        return json({'visibility': visibility});
      case ('run', 'list'):
        final r = run_;
        return json([if (r != null && r['headBranch'] == after('--branch')) r]);
      case ('run', 'view'):
        return json(run_);
      case ('run', 'download'):
        File('${after('--dir')}/$installer')
          ..createSync(recursive: true)
          ..writeAsStringSync('abc');
        return const CommandResult(0, '', '');
      case ('workflow', 'run'):
        return const CommandResult(0, '', '');
      case ('release', 'view'):
        return json(release);
      case ('release', 'download'):
        if (sumsFail) return const CommandResult(1, '', 'network');
        File('${after('--dir')}/SHA256SUMS.txt').writeAsStringSync(oldSums!);
        return const CommandResult(0, '', '');
      case ('release', 'upload'):
        for (final p in args.skip(4).where((a) => !a.startsWith('--'))) {
          uploaded[File(p).uri.pathSegments.last] = File(p).readAsStringSync();
        }
        return const CommandResult(0, '', '');
    }
    return const CommandResult(1, '', 'unexpected');
  }
}

// sha256('abc')
const _abc = 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';

void main() {
  late Directory tmp;
  late RepoController repo;
  late _FakeGh gh;
  late String sha;

  Future<String> git(String cwd, List<String> args) async {
    final r = await Process.run('git', args, workingDirectory: cwd);
    if (r.exitCode != 0) fail('git ${args.join(' ')}: ${r.stderr}');
    return (r.stdout as String).trim();
  }

  Map<String, Object?> runOn(String ref, {String? commit, String status = 'completed', String conclusion = 'success'}) => {
        'databaseId': 7,
        'workflowName': 'Build Windows',
        'status': status,
        'conclusion': conclusion,
        'url': 'https://github.com/example/demo/actions/runs/7',
        'headBranch': ref,
        'headSha': commit ?? sha,
        'createdAt': '2027-01-02T00:00:00Z',
      };

  Map<String, Object?> draft(List<String> assets) => {
        'tagName': 'v1.0.0',
        'name': 'App v1.0.0',
        'url': 'https://github.com/example/demo/releases/tag/v1.0.0',
        'isDraft': true,
        'assets': [for (final a in assets) {'name': a, 'size': 1}],
      };

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('win_build');
    await git(tmp.path, ['init', '-q', '--bare', '-b', 'main', 'remote.git']);
    await git(tmp.path, ['clone', '-q', 'remote.git', 'a']);
    final a = '${tmp.path}/a';
    for (final c in [
      ['user.email', 't@example.com'],
      ['user.name', 'Test'],
      ['commit.gpgsign', 'false'],
      ['tag.gpgsign', 'false'],
    ]) {
      await git(a, ['config', ...c]);
    }
    File('$a/.github/workflows/$windowsBuildWorkflow')
      ..createSync(recursive: true)
      ..writeAsStringSync('on:\n  workflow_dispatch:\n');
    await git(a, ['add', '-A']);
    await git(a, ['commit', '-q', '-m', 'chore: init']);
    await git(a, ['tag', '-a', 'v1.0.0', '-m', 'v1.0.0']);
    await git(a, ['push', '-q', '-u', 'origin', 'main', '--tags']);
    await git(a, ['switch', '-q', '-c', 'staging']);
    await git(a, ['push', '-q', '-u', 'origin', 'staging']);
    await git(a, ['switch', '-q', '-c', 'not-pushed']);
    sha = await git(a, ['rev-parse', 'HEAD']);
    gh = _FakeGh();
    repo = (await RepoController.open(gh, a)).$1!;
    await repo.loadVisibility();
  });

  tearDown(() {
    repo.dispose();
    deleteTemp(tmp);
  });

  group('when it can be used', () {
    test('private with the workflow only', () async {
      expect(canBuildWindowsOnGitHub(repo), isTrue);
      gh.visibility = 'PUBLIC';
      await repo.loadVisibility();
      expect(canBuildWindowsOnGitHub(repo), isFalse);
      repo.isPublic = null;
      expect(canBuildWindowsOnGitHub(repo), isFalse);
    });

    test('not without the workflow', () {
      File('${repo.root}/.github/workflows/$windowsBuildWorkflow').deleteSync();
      expect(canBuildWindowsOnGitHub(repo), isFalse);
    });

    test('offers pushed branches and the latest tag', () {
      expect(windowsBuildRefs(repo), unorderedEquals(['main', 'staging', 'v1.0.0']));
    });
  });

  test('checksums: only this file\'s line changes', () {
    expect(mergeChecksums('', 'b.exe', '2'), '2  b.exe\n');
    expect(mergeChecksums('1  a.dmg\r\n9 *b.exe\r\n', 'b.exe', '2'), '1  a.dmg\n2  b.exe\n');
  });

  group('upload to the release', () {
    Future<UploadResult> upload() =>
        uploadWindowsBuild(repo, WorkflowRun.fromJson(gh.run_!), 'v1.0.0', remote: 'origin');

    test('adds the installer and keeps the other OS\'s checksum', () async {
      gh
        ..run_ = runOn('v1.0.0')
        ..release = draft(['App-1.0.0-macos-universal.dmg', 'SHA256SUMS.txt'])
        ..oldSums = '111  App-1.0.0-macos-universal.dmg\n';
      expect((await upload()).problem, isNull);
      expect(gh.uploaded.keys, unorderedEquals(['App-1.0.0-windows-x64-setup.exe', 'SHA256SUMS.txt']));
      expect(gh.uploaded['SHA256SUMS.txt'],
          '111  App-1.0.0-macos-universal.dmg\n$_abc  App-1.0.0-windows-x64-setup.exe\n');
    });

    test('refuses a build of another commit', () async {
      gh
        ..run_ = runOn('v1.0.0', commit: 'f' * 40)
        ..release = draft([]);
      expect((await upload()).problem, UploadProblem.otherCommit);
      expect(gh.uploaded, isEmpty);
    });

    test('refuses a branch build\'s file name', () async {
      gh
        ..run_ = runOn('v1.0.0')
        ..release = draft([])
        ..installer = 'App-1.0.0-abcdef1-windows-x64-setup.exe';
      expect((await upload()).problem, UploadProblem.noInstaller);
      expect(gh.uploaded, isEmpty);
    });

    test('stops when there is no release, or its checksums cannot be read', () async {
      gh.run_ = runOn('v1.0.0');
      expect((await upload()).problem, UploadProblem.noRelease);
      gh
        ..release = draft(['SHA256SUMS.txt'])
        ..sumsFail = true;
      expect((await upload()).problem, UploadProblem.command);
      expect(gh.uploaded, isEmpty);
    });
  });

  group('card', () {
    final revealed = <String>[];

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    Future<void> pump(WidgetTester tester, {String? ref}) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: RepoScope(
            repo: repo,
            environment: const EnvironmentStatus(
              gitVersion: '2.50.0',
              ghVersion: '2.90.0',
              ghLogins: {'github.com': 'example'},
              checked: true,
            ),
            child: SingleChildScrollView(
              child: WindowsBuildCard(
                repo: repo,
                initialRef: ref,
                pickFolder: ({confirmButtonText}) async => tmp.path,
                reveal: (p) async => revealed.add(p),
              ),
            ),
          ),
        ),
      ));
      await settle(tester);
    }

    testWidgets('public: nothing', (tester) async {
      repo.isPublic = true;
      await pump(tester);
      expect(find.text('Windows 빌드 (GitHub)'), findsNothing);
      expect(gh.gh.where((a) => a[1] == 'run'), isEmpty);
    });

    testWidgets('starts on the chosen branch after asking, then waits', (tester) async {
      await pump(tester, ref: 'staging');
      await tester.tap(find.text('Windows 빌드'));
      await settle(tester);
      expect(gh.gh.where((a) => a[1] == 'workflow'), isEmpty);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Windows 빌드')));
      await settle(tester);
      expect(gh.gh, contains(equals(['gh', 'workflow', 'run', windowsBuildWorkflow, '--ref', 'staging'])));
      expect(find.textContaining('기다리는 중'), findsOneWidget);
      // 목록에 나타나면 그 실행을 보인다.
      gh.run_ = runOn('staging', status: 'in_progress', conclusion: '');
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      expect(find.textContaining('기다리는 중'), findsNothing);
      expect(find.textContaining('Build Windows'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('branch build: download only', (tester) async {
      gh.run_ = runOn('staging');
      await pump(tester, ref: 'staging');
      expect(find.text('릴리스에 올리기'), findsNothing);
      await tester.tap(find.text('설치 파일 받기'));
      await settle(tester);
      expect(revealed.single, endsWith('windows-build-7'));
      expect(File('${revealed.single}/${gh.installer}').existsSync(), isTrue);
    });

    testWidgets('tag build: offers the release only while Windows is missing', (tester) async {
      gh
        ..run_ = runOn('v1.0.0')
        ..release = draft(['App-1.0.0-macos-universal.dmg']);
      await pump(tester, ref: 'v1.0.0');
      expect(find.text('릴리스에 올리기'), findsOneWidget);
      gh.release = draft(['App-1.0.0-macos-universal.dmg', 'App-1.0.0-windows-x64-setup.exe']);
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await settle(tester);
      expect(find.text('릴리스에 올리기'), findsNothing);
    });
  });
}

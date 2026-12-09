// 게시되지 않은 릴리스를 같은 버전으로 다시 태그하기 (release/retag.dart).

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/github/models.dart';
import 'package:daylight_taskbench/docks/branch/release/retag.dart';
import 'package:daylight_taskbench/docks/branch/ui/tabs/release_list.dart';
import 'package:daylight_taskbench/l10n/app_localizations_ko.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../os_screen.dart';

Future<String> git(String cwd, List<String> args) async {
  final r = await Process.run('git', args, workingDirectory: cwd);
  if (r.exitCode != 0) fail('git ${args.join(' ')}: ${r.stderr}');
  return (r.stdout as String).trim();
}

void main() {
  group('commands', () {
    test('order: remote tag → local tag → annotated tag → push, the draft release is never touched', () {
      final c = retagCommands(
        tag: 'v0.5.0',
        remote: 'origin',
        message: 'Tube 0.5.0',
        target: 'abc123',
      );
      expect(c, [
        ['git', 'push', 'origin', '--delete', 'refs/tags/v0.5.0'],
        ['git', 'tag', '-d', 'v0.5.0'],
        ['git', 'tag', '-a', 'v0.5.0', '-m', 'Tube 0.5.0', 'abc123'],
        ['git', 'push', 'origin', 'refs/tags/v0.5.0'],
      ]);
    });

    test('skips what does not exist', () {
      final c = retagCommands(
        tag: 'v1.0.0',
        remote: 'origin',
        message: 'm',
        target: 'abc',
        deleteRemoteTag: false,
        deleteLocalTag: false,
      );
      expect(c.length, 2);
      expect(c.expand((x) => x), isNot(contains('gh')));
      expect(c.first.take(3), ['git', 'tag', '-a']);
    });

    test(
      'tag message drops the v prefix',
      () => expect(
        retagMessage('Daylight Tube', 'v0.5.0'),
        'Daylight Tube 0.5.0',
      ),
    );

    test('only "release not found" counts as no release', () {
      expect(
        isReleaseNotFound(const CommandResult(1, '', 'release not found')),
        isTrue,
      );
      expect(
        isReleaseNotFound(const CommandResult(1, '', 'HTTP 502: Bad Gateway')),
        isFalse,
      );
      expect(isReleaseNotFound(const CommandResult(0, '', '')), isFalse);
    });
  });

  group('assets that stay on the draft', () {
    RetagPlan plan(List<String>? names, {bool known = true}) => RetagPlan(
      tag: 'v0.5.0',
      remote: 'origin',
      targetRef: 'origin/main',
      fromCommit: 'a',
      toCommit: 'b',
      fromLabel: '9ce83bc old',
      toLabel: 'c2193d1 new',
      message: 'm',
      release: names == null
          ? null
          : GitHubRelease(
              tag: 'v0.5.0',
              name: 'Tube v0.5.0',
              url: '',
              draft: true,
              assets: [for (final n in names) ReleaseAsset(n, 1)],
            ),
      localTag: true,
      remoteTag: true,
      assetsKnown: known,
    );

    test(
      'OS by file name, checksum files excluded, re-upload order is stable',
      () {
        final a = RetagAssets([
          'Tube-0.5.0-windows-x64-setup.exe',
          'Tube-0.5.0-macos.dmg',
          'Tube-0.5.0.apk',
          'SHA256SUMS.txt',
          'notes.bin',
        ]);
        expect(a.osOf('SHA256SUMS.txt'), isNull);
        expect(a.osOf('notes.bin'), isNull);
        expect(a.redo, [RetagOs.macos, RetagOs.windows, RetagOs.android]);
        expect(a.redoLabel, 'macOS, Windows, Android');
        expect(a.hasChecksum, isTrue);
      },
    );

    test('confirm message lists every file by name with its OS', () {
      final m = retagConfirmMessage(
        AppLocalizationsKo(),
        plan([
          'Tube-0.5.0-windows-x64-setup.exe',
          'Tube-0.5.0-macos.dmg',
          'SHA256SUMS.txt',
        ]),
      );
      expect(m, contains('• Tube-0.5.0-windows-x64-setup.exe (Windows)'));
      expect(m, contains('• Tube-0.5.0-macos.dmg (macOS)'));
      expect(m, contains('• SHA256SUMS.txt\n'.trim()));
      expect(m, contains('macOS, Windows는 각 컴퓨터에서 새 태그로 다시 패키징해 올리세요'));
      expect(m, contains('체크섬'));
      expect(m, contains('옛 커밋으로 만든 것일 수 있습니다'));
      expect(m, contains('초안에 남는 파일'));
      expect(m, contains('9ce83bc old → c2193d1 new'));
    });

    test('unreadable assets are said out loud, not skipped', () {
      final m = retagConfirmMessage(
        AppLocalizationsKo(),
        plan([], known: false),
      );
      expect(m, contains('확인하지 못했습니다'));
      expect(m, isNot(contains('초안에 남는 파일:')));
    });

    test('no draft / no files says so', () {
      expect(
        retagConfirmMessage(AppLocalizationsKo(), plan(null)),
        contains('올려 둔 파일이 없습니다'),
      );
    });
  });

  group('with real git', () {
    late Directory tmp;
    late RepoController repo;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('retag');
      final runner = CommandRunner(
        log: CommandLog(),
        path: Platform.environment['PATH'] ?? '',
      );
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
      File('$a/f.txt').writeAsStringSync('1\n');
      await git(a, ['add', '-A']);
      await git(a, ['commit', '-q', '-m', 'first']);
      await git(a, ['tag', '-a', 'v0.5.0', '-m', 'old']);
      await git(a, ['push', '-q', '-u', 'origin', 'main', '--tags']);
      File('$a/f.txt').writeAsStringSync('2\n');
      await git(a, ['commit', '-q', '-am', 'fix: signing']);
      await git(a, ['push', '-q']);
      repo = (await RepoController.open(runner, a)).$1!;
    });
    tearDown(() {
      repo.dispose();
      deleteTemp(tmp);
    });

    test(
      'without a GitHub remote it refuses (publication cannot be verified)',
      () async {
        final r = await planRetag(
          repo,
          'v0.5.0',
          remote: 'origin',
          displayName: 'Tube',
        );
        expect(r.plan, isNull);
        expect(r.refusal, RetagRefusal.noGithub);
      },
    );

    test('the git commands move the tag to the new commit, locally and on the remote', () async {
      final a = '${tmp.path}/a';
      final head = await git(a, ['rev-parse', 'HEAD']);
      final old = await git(a, ['rev-list', '-n', '1', 'v0.5.0']);
      expect(old, isNot(head));
      final git_ = retagCommands(
        tag: 'v0.5.0',
        remote: 'origin',
        message: 'Tube 0.5.0',
        target: head,
      );
      final r = await repo.executeAll(git_);
      expect(r.ok, isTrue, reason: r.combined);
      expect(await git(a, ['rev-list', '-n', '1', 'v0.5.0']), head);
      expect(await git(a, ['cat-file', '-t', 'v0.5.0']), 'tag'); // 주석 태그
      expect(
        await git(a, ['tag', '-l', '--format=%(contents:subject)', 'v0.5.0']),
        'Tube 0.5.0',
      );
      expect(
        await git('${tmp.path}/remote.git', ['rev-list', '-n', '1', 'v0.5.0']),
        head,
      );
    });
  });
}

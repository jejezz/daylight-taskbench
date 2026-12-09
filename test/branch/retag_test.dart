// 게시되지 않은 릴리스를 같은 버전으로 다시 태그하기 (release/retag.dart).

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/release/retag.dart';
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
    test('order: release → remote tag → local tag → annotated tag → push', () {
      final c = retagCommands(tag: 'v0.5.0', remote: 'origin', message: 'Tube 0.5.0', target: 'abc123');
      expect(c, [
        ['gh', 'release', 'delete', 'v0.5.0', '--yes'],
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
        deleteRelease: false,
        deleteRemoteTag: false,
        deleteLocalTag: false,
      );
      expect(c.length, 2);
      expect(c.first.take(3), ['git', 'tag', '-a']);
    });

    test('tag message drops the v prefix', () => expect(retagMessage('Daylight Tube', 'v0.5.0'), 'Daylight Tube 0.5.0'));

    test('only "release not found" counts as no release', () {
      expect(isReleaseNotFound(const CommandResult(1, '', 'release not found')), isTrue);
      expect(isReleaseNotFound(const CommandResult(1, '', 'HTTP 502: Bad Gateway')), isFalse);
      expect(isReleaseNotFound(const CommandResult(0, '', '')), isFalse);
    });
  });

  group('with real git', () {
    late Directory tmp;
    late RepoController repo;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('retag');
      final runner = CommandRunner(log: CommandLog(), path: Platform.environment['PATH'] ?? '');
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

    test('without a GitHub remote it refuses (publication cannot be verified)', () async {
      final r = await planRetag(repo, 'v0.5.0', remote: 'origin', displayName: 'Tube');
      expect(r.plan, isNull);
      expect(r.refusal, RetagRefusal.noGithub);
    });

    test('the git commands move the tag to the new commit, locally and on the remote', () async {
      final a = '${tmp.path}/a';
      final head = await git(a, ['rev-parse', 'HEAD']);
      final old = await git(a, ['rev-list', '-n', '1', 'v0.5.0']);
      expect(old, isNot(head));
      final git_ = retagCommands(tag: 'v0.5.0', remote: 'origin', message: 'Tube 0.5.0', target: head, deleteRelease: false);
      final r = await repo.executeAll(git_);
      expect(r.ok, isTrue, reason: r.combined);
      expect(await git(a, ['rev-list', '-n', '1', 'v0.5.0']), head);
      expect(await git(a, ['cat-file', '-t', 'v0.5.0']), 'tag'); // 주석 태그
      expect(await git(a, ['tag', '-l', '--format=%(contents:subject)', 'v0.5.0']), 'Tube 0.5.0');
      expect(await git('${tmp.path}/remote.git', ['rev-list', '-n', '1', 'v0.5.0']), head);
    });
  });
}

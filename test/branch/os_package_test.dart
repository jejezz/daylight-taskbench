// 두 번째 OS부터 이미 있는 태그로 패키지만 더하기 (os_package.dart).

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/release/os_package.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import '../os_screen.dart';

late Directory tmp;
late CommandRunner runner;
final opened = <RepoController>[];

Future<String> git(String cwd, List<String> args) async {
  final r = await Process.run('git', args, workingDirectory: cwd);
  if (r.exitCode != 0) fail('git ${args.join(' ')}: ${r.stderr}');
  return (r.stdout as String).trim();
}

String slash(String p) => p.replaceAll('\\', '/');

/// bare 원격 + 복제본. 가짜 package.sh는 실행된 폴더와 인자를 [out]에 적는다. v1.0.0 태그가 push되어 있다.
Future<RepoController> setUpRepo(File out) async {
  await git(tmp.path, ['init', '-q', '--bare', '-b', 'main', 'remote.git']);
  await git(tmp.path, ['clone', '-q', '--config', 'core.autocrlf=false', 'remote.git', 'a']);
  final a = '${tmp.path}/a';
  for (final c in [
    ['user.email', 't@example.com'],
    ['user.name', 'Test'],
    ['commit.gpgsign', 'false'],
    ['core.autocrlf', 'false'],
    ['tag.gpgsign', 'false'],
  ]) {
    await git(a, ['config', ...c]);
  }
  Directory('$a/scripts').createSync();
  File('$a/scripts/package.sh').writeAsStringSync(
    '#!/bin/bash\necho "\$(pwd) \$1 \$2" > "${slash(out.path)}"\n',
  );
  File('$a/f.txt').writeAsStringSync('base\n');
  await git(a, ['add', '-A']);
  await git(a, ['commit', '-q', '-m', 'chore: init']);
  await git(a, ['tag', '-a', 'v1.0.0', '-m', 'v1.0.0']);
  await git(a, ['push', '-q', '-u', 'origin', 'main', '--tags']);
  final (repo, _) = await RepoController.open(runner, a);
  opened.add(repo!);
  return repo;
}

void main() {
  group('OS of an asset', () {
    test('reads the OS from the file name', () {
      expect(
        packageOsOf('DaylightTaskbench-0.8.0-macos-universal.dmg'),
        PackageOs.macos,
      );
      expect(
        packageOsOf('DaylightTaskbench-0.8.0-windows-x64-setup.exe'),
        PackageOs.windows,
      );
      expect(packageOsOf('app-1.0.0-linux-x64.tar.gz'), PackageOs.linux);
      expect(packageOsOf('App.AppImage'), PackageOs.linux);
      expect(packageOsOf('Setup.msi'), PackageOs.windows);
      expect(packageOsOf('SHA256SUMS.txt'), isNull);
    });

    test('Linux is optional: macOS + Windows is complete', () {
      final both = PackageCoverage([
        'a-macos.dmg',
        'a-windows-setup.exe',
        'SHA256SUMS.txt',
      ]);
      expect(both.complete, isTrue);
      expect(both.has(PackageOs.linux), isFalse);

      final macOnly = PackageCoverage(['a-macos.dmg', 'a-linux.AppImage']);
      expect(macOnly.complete, isFalse);
      expect(macOnly.missing, [PackageOs.windows]);

      expect(PackageCoverage(const []).missing, [
        PackageOs.macos,
        PackageOs.windows,
      ]);
    });

    test(
      'preview builds in a temporary worktree only when the checkout differs',
      () {
        expect(packageCommandsFor('v1.0.0', inPlace: true), [
          ['bash', 'scripts/package.sh', '--upload', 'v1.0.0'],
        ]);
        final away = packageCommandsFor(
          'v1.0.0',
          inPlace: false,
          worktree: '/t/w',
        );
        expect(away.first, [
          'git',
          'worktree',
          'add',
          '--detach',
          '/t/w',
          'v1.0.0',
        ]);
        expect(away[1], ['bash', 'scripts/package.sh', '--upload', 'v1.0.0']);
        expect(away.last, ['git', 'worktree', 'remove', '--force', '/t/w']);
      },
    );
  });

  group('with real git', () {
    late File out;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('os_package');
      runner = CommandRunner(
        log: CommandLog(),
        path: Platform.environment['PATH'] ?? '',
      );
      out = File('${tmp.path}/out.txt');
    });
    tearDown(() async {
      for (final r in opened) {
        r.dispose();
      }
      opened.clear();
      deleteTemp(tmp);
    });

    test(
      'checkout matches the tag until a new commit, and a missing tag is null',
      () async {
        final repo = await setUpRepo(out);
        expect(
          await checkoutMatchesTag(repo, 'v1.0.0'),
          isTrue,
        );

        File('${repo.root}/f.txt').writeAsStringSync('next\n');
        await git(repo.root, ['commit', '-q', '-am', 'feat: next']);
        expect(
          await checkoutMatchesTag(repo, 'v1.0.0'),
          isFalse,
        );
        expect(
          await checkoutMatchesTag(repo, 'v9.9.9'),
          isNull,
        );
      },
    );

    test('a tag only on the remote is fetched by the sync', () async {
      final repo = await setUpRepo(out);
      await git(repo.root, ['tag', '-d', 'v1.0.0']);
      expect(await checkoutMatchesTag(repo, 'v1.0.0'), isNull);
      final sync = await syncTagFromRemote(repo, 'v1.0.0', remote: 'origin');
      expect(sync.ok, isTrue);
      expect(sync.updated, isFalse);
      expect(await checkoutMatchesTag(repo, 'v1.0.0'), isTrue);
    });

    test('an old local tag is replaced by the re-tagged remote one (second computer)', () async {
      final repo = await setUpRepo(out);
      final a = repo.root;
      final oldSha = await git(a, ['rev-list', '-n', '1', 'v1.0.0']);
      // 다른 컴퓨터가 새 커밋에 다시 태그해 원격에 올린다.
      await git(tmp.path, ['clone', '-q', 'remote.git', 'b']);
      final b = '${tmp.path}/b';
      for (final c in [
        ['user.email', 't@example.com'],
        ['user.name', 'Test'],
        ['commit.gpgsign', 'false'],
        ['tag.gpgsign', 'false'],
      ]) {
        await git(b, ['config', ...c]);
      }
      File('$b/f.txt').writeAsStringSync('fixed\n');
      await git(b, ['commit', '-q', '-am', 'fix: signing']);
      await git(b, ['push', '-q']);
      final newSha = await git(b, ['rev-parse', 'HEAD']);
      await git(b, ['push', '-q', 'origin', '--delete', 'refs/tags/v1.0.0']);
      await git(b, ['tag', '-d', 'v1.0.0']);
      await git(b, ['tag', '-a', 'v1.0.0', '-m', 'again']);
      await git(b, ['push', '-q', 'origin', 'refs/tags/v1.0.0']);

      // a는 옛 로컬 태그를 가졌고, 보통의 fetch는 태그를 갱신하지 않는다.
      await git(a, ['fetch', '-q', 'origin']);
      expect(await git(a, ['rev-list', '-n', '1', 'v1.0.0']), oldSha);

      final sync = await syncTagFromRemote(repo, 'v1.0.0', remote: 'origin');
      expect(sync.ok, isTrue, reason: sync.error);
      expect(sync.updated, isTrue);
      expect(sync.from, oldSha.substring(0, 7));
      expect(sync.to, newSha.substring(0, 7));
      expect(await git(a, ['rev-list', '-n', '1', 'v1.0.0']), newSha);

      // 임시 worktree 빌드도 새 커밋으로 한다 (a의 체크아웃은 아직 옛 커밋).
      expect(await checkoutMatchesTag(repo, 'v1.0.0'), isFalse);
      final r = await uploadPackageForTag(repo, 'v1.0.0', inPlace: false);
      expect(r.ok, isTrue, reason: r.combined);
      expect(File('${tmp.path}/out.txt').existsSync(), isTrue);
    });

    test('a tag the remote does not have stops the sync instead of using the local one', () async {
      final repo = await setUpRepo(out);
      await git(repo.root, ['tag', 'v2.0.0']); // 로컬에만 있다
      final sync = await syncTagFromRemote(repo, 'v2.0.0', remote: 'origin');
      expect(sync.ok, isFalse);
      expect(sync.error, isNotEmpty);
      final bad = await syncTagFromRemote(repo, 'v1.0.0', remote: 'no-such-remote');
      expect(bad.ok, isFalse);
    });

    test('builds in place when the checkout matches', () async {
      final repo = await setUpRepo(out);
      final r = await uploadPackageForTag(repo, 'v1.0.0', inPlace: true);
      expect(r.ok, isTrue, reason: r.combined);
      expect(
        slash(out.readAsStringSync().trim()),
        endsWith('/a --upload v1.0.0'),
      );
    });

    test('builds a different checkout in a temporary worktree and leaves the branch alone', () async {
      final repo = await setUpRepo(out);
      File('${repo.root}/f.txt').writeAsStringSync('next\n');
      await git(repo.root, ['commit', '-q', '-am', 'feat: next']);
      File('${repo.root}/f.txt').writeAsStringSync('uncommitted\n');

      final r = await uploadPackageForTag(repo, 'v1.0.0', inPlace: false);
      expect(r.ok, isTrue, reason: r.combined);

      final ran = slash(out.readAsStringSync().trim());
      expect(ran, contains('taskbench-package-'));
      expect(ran, endsWith('--upload v1.0.0'));
      // 임시 worktree는 지워지고 지금 브랜치·변경은 그대로다.
      expect(
        await git(repo.root, ['worktree', 'list', '--porcelain']),
        isNot(contains('taskbench-package-')),
      );
      expect(await git(repo.root, ['branch', '--show-current']), 'main');
      expect(File('${repo.root}/f.txt').readAsStringSync(), 'uncommitted\n');
      expect(repo.busy, isFalse);
    });
  });
}

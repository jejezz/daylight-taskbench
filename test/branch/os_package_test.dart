// 두 번째 OS부터 이미 있는 태그로 패키지만 더하기 (os_package.dart).

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/release/os_package.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:flutter_test/flutter_test.dart';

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
      // Windows에서는 git이 잠시 파일을 잡고 있어 바로 지우지 못할 때가 있다. 임시 폴더라 남아도 괜찮다.
      for (var i = 0; i < 5; i++) {
        try {
          await tmp.delete(recursive: true);
          return;
        } on FileSystemException {
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
      }
    });

    test(
      'checkout matches the tag until a new commit, and a missing tag is null',
      () async {
        final repo = await setUpRepo(out);
        expect(
          await checkoutMatchesTag(repo, 'v1.0.0', remote: 'origin'),
          isTrue,
        );

        File('${repo.root}/f.txt').writeAsStringSync('next\n');
        await git(repo.root, ['commit', '-q', '-am', 'feat: next']);
        expect(
          await checkoutMatchesTag(repo, 'v1.0.0', remote: 'origin'),
          isFalse,
        );
        expect(
          await checkoutMatchesTag(repo, 'v9.9.9', remote: 'origin'),
          isNull,
        );
      },
    );

    test('a tag only on the remote is fetched first', () async {
      final repo = await setUpRepo(out);
      await git(repo.root, ['tag', '-d', 'v1.0.0']);
      expect(
        await checkoutMatchesTag(repo, 'v1.0.0', remote: 'origin'),
        isTrue,
      );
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

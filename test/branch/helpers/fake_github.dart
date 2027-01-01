// GitHub 대신 답하는 가짜: gh의 PR·릴리스·Actions 만 흉내 내고, 커밋·push·병합은 로컬 bare 원격으로 진짜로 한다.

import 'dart:convert';
import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';

class FakeGitHub extends CommandRunner {
  FakeGitHub({required this.bare}) : super(log: CommandLog(), path: Platform.environment['PATH'] ?? '');

  /// 로컬 bare 원격의 경로.
  final String bare;

  final prs = <Map<String, Object?>>[];

  /// 실행한 gh 명령 (읽기 포함).
  final gh = <String>[];

  /// CI가 만든 릴리스가 프리릴리스로 표시됐는가.
  bool prerelease = false;

  Future<void> _git(String cwd, List<String> args) async {
    final r = await Process.run('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', ...args], workingDirectory: cwd);
    if (r.exitCode != 0) throw StateError('git ${args.join(' ')}: ${r.stderr}');
  }

  Future<void> _merge(Map<String, Object?> pr, {required bool deleteBranch}) async {
    final work = await Directory.systemTemp.createTemp('fake_github');
    try {
      await _git(work.path, ['clone', '-q', bare, 'w']);
      final w = '${work.path}/w';
      await _git(w, ['checkout', '-q', pr['baseRefName']! as String]);
      await _git(w, ['merge', '-q', '--no-ff', '-m', 'Merge pull request #${pr['number']}', 'origin/${pr['headRefName']}']);
      await _git(w, ['push', '-q', 'origin', 'HEAD']);
      if (deleteBranch) await _git(w, ['push', '-q', 'origin', '--delete', pr['headRefName']! as String]);
    } finally {
      await work.delete(recursive: true);
    }
    pr['state'] = 'MERGED';
  }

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
    gh.add(args.join(' '));
    String opt(String name) => args[args.indexOf(name) + 1];
    CommandResult ok(Object json) => CommandResult(0, jsonEncode(json), '');
    const none = CommandResult(1, '', 'not found');
    Map<String, Object?>? find(String ref) =>
        prs.where((p) => '${p['number']}' == ref || p['headRefName'] == ref).lastOrNull;
    const run = {
      'databaseId': 7,
      'workflowName': 'Release',
      'status': 'completed',
      'conclusion': 'success',
      'url': 'u',
      'jobs': <Object>[],
    };
    switch ((args[1], args[2])) {
      case ('repo', 'view'):
        return ok({'visibility': 'PUBLIC'});
      case ('pr', 'list'):
        return ok([
          for (final p in prs)
            if (p['state'] == 'OPEN' && (!args.contains('--head') || p['headRefName'] == opt('--head'))) p,
        ]);
      case ('pr', 'view'):
        final p = find(args[3]);
        return p == null ? none : ok(p);
      case ('pr', 'create'):
        prs.add({
          'number': prs.length + 1,
          'title': opt('--title'),
          'url': 'https://github.com/example/demo/pull/${prs.length + 1}',
          'state': 'OPEN',
          'mergeable': 'MERGEABLE',
          'headRefName': opt('--head'),
          'baseRefName': opt('--base'),
          'body': stdin,
        });
        return const CommandResult(0, '', '');
      case ('pr', 'merge'):
        await _merge(find(args[3])!, deleteBranch: args.contains('--delete-branch'));
        return const CommandResult(0, '', '');
      case ('run', 'list'):
        return ok([run]);
      case ('run', 'view'):
        return ok(run);
      case ('release', 'view'):
        return ok({'tagName': args[3], 'name': args[3], 'url': 'u', 'isPrerelease': prerelease, 'assets': <Object>[]});
      case ('release', 'edit'):
        prerelease = args.contains('--prerelease=true');
        return const CommandResult(0, '', '');
      default:
        return none;
    }
  }
}

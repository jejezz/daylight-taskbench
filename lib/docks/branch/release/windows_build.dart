/// 비공개 저장소에서 원할 때만 Windows 설치 파일을 GitHub에서 만든다 (PLAN.md 결정 39).
///
/// 공개 저장소는 릴리스 워크플로가 모든 OS를 빌드하므로 쓰지 않는다. 워크플로는 규약 템플릿의
/// `build-windows.yml`이고 `scripts/package.sh`를 Windows 러너에서 돌려 아티팩트 하나를 남긴다.
/// 진행 상태는 GitHub의 실행 목록에서 읽는다 — 앱을 껐다 켜도 이어진다.
library;

import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:daylight_taskbench/core/command_runner.dart';

import '../git/commands.dart';
import '../github/models.dart';
import '../repo/repo_controller.dart';
import 'os_package.dart';
import 'repo_release_info.dart';

/// 규약 템플릿의 파일 이름과 아티팩트 이름. 둘 다 이것으로 알아본다.
const windowsBuildWorkflow = 'build-windows.yml';
const windowsBuildArtifact = 'windows-installer';

const _sums = 'SHA256SUMS.txt';

/// 이 저장소에서 쓸 수 있는가: **비공개**이고 손으로 실행하는 워크플로가 있다. 공개 여부를 모르면 쓰지 않는다.
bool canBuildWindowsOnGitHub(RepoController repo) {
  if (repo.githubRemote == null || repo.isPublic != false) return false;
  final file = File('${repo.root}/.github/workflows/$windowsBuildWorkflow');
  return file.existsSync() && parseWorkflowTriggers(file.readAsStringSync()).$2;
}

/// 빌드할 수 있는 곳: GitHub에 올라간 브랜치(최근 것 먼저)와 가장 최근 버전 태그.
List<String> windowsBuildRefs(RepoController repo) {
  final remote = repo.githubRemote?.name;
  final branches = repo.remoteBranches.where((b) => b.remoteName == remote && b.shortName != 'HEAD').toList()
    ..sort((a, b) => (b.lastCommit ?? DateTime(0)).compareTo(a.lastCommit ?? DateTime(0)));
  final tag = repo.tags.where((t) => t.version != null).firstOrNull;
  return {for (final b in branches) b.shortName, ?tag?.name}.toList();
}

/// 올리지 못한 이유. [command]면 [UploadResult.result]에 명령의 출력이 있다.
enum UploadProblem { noRelease, otherCommit, noInstaller, command }

class UploadResult {
  const UploadResult.ok() : problem = null, result = const CommandResult(0, '', '');
  const UploadResult.failed(UploadProblem this.problem, [this.result = const CommandResult(1, '', '')]);

  final UploadProblem? problem;
  final CommandResult result;
}

/// `SHA256SUMS.txt`에서 [name]의 줄만 바꾼다 (`package.sh`와 같은 규칙: 다른 OS의 줄은 그대로).
String mergeChecksums(String old, String name, String hash) {
  final lines = {
    for (final raw in old.split('\n'))
      if (RegExp(r'^(\S+)\s+\*?(\S+)$').firstMatch(raw.trim()) case final m?) m[2]!: m[1]!,
  };
  lines[name] = hash;
  final names = lines.keys.toList()..sort();
  return [for (final n in names) '${lines[n]}  $n\n'].join();
}

/// [tag]에서 돈 [run]의 설치 파일을 그 릴리스에 올린다. 빌드한 커밋이 원격의 태그와 다르면(다시 태그한
/// 뒤의 옛 빌드) 올리지 않는다. 릴리스는 만들지 않는다 — macOS 패키지가 먼저 초안을 만든다.
Future<UploadResult> uploadWindowsBuild(RepoController repo, WorkflowRun run, String tag, {required String remote}) async {
  final sync = await syncTagFromRemote(repo, tag, remote: remote);
  if (!sync.ok) return UploadResult.failed(UploadProblem.command, CommandResult(1, '', sync.error));
  final commit = await repo.read(['git', 'rev-list', '-n', '1', 'refs/tags/$tag']);
  if (run.headSha.isEmpty || commit.stdout.trim() != run.headSha) return const UploadResult.failed(UploadProblem.otherCommit);

  final view = await repo.read(GhCommands.releaseView(tag));
  final release = view.ok ? GitHubRelease.parse(view.stdout) : null;
  if (release == null) return UploadResult.failed(UploadProblem.noRelease, view);

  final dir = await Directory.systemTemp.createTemp('taskbench-windows-');
  try {
    final got = await repo.execute(GhCommands.runDownload(run.id, windowsBuildArtifact, dir.path));
    if (!got.ok) return UploadResult.failed(UploadProblem.command, got);
    final suffix = '-${tag.replaceFirst('v', '')}-windows-x64-setup.exe';
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith(suffix)).toList();
    if (files.length != 1) return const UploadResult.failed(UploadProblem.noInstaller);
    final installer = files.single;
    final name = installer.uri.pathSegments.last;

    // 체크섬을 못 받으면 여기서 멈춘다 — 계속하면 다른 OS의 줄이 사라진다.
    final sums = File('${dir.path}${Platform.pathSeparator}$_sums');
    if (release.assets.any((a) => a.name == _sums)) {
      final old = await repo.execute(GhCommands.releaseDownload(tag, _sums, dir.path));
      if (!old.ok) return UploadResult.failed(UploadProblem.command, old);
    }
    final hash = (await sha256.bind(installer.openRead()).first).toString();
    sums.writeAsStringSync(mergeChecksums(sums.existsSync() ? sums.readAsStringSync() : '', name, hash));

    final up = await repo.execute(GhCommands.releaseUpload(tag, [installer.path, sums.path], replace: true));
    return up.ok ? const UploadResult.ok() : UploadResult.failed(UploadProblem.command, up);
  } finally {
    try {
      await dir.delete(recursive: true);
    } on FileSystemException {
      // 임시 폴더라 남아도 괜찮다.
    }
  }
}

/// 로컬 방식 릴리스의 "OS마다 따로 올리기" (PLAN.md 3.8.4).
///
/// 첫 OS는 릴리스 마법사(버전 올림 → 태그 → 패키지)로 올리고, 두 번째 OS부터는 이미 있는 태그로
/// 이 컴퓨터의 패키지만 만들어 같은 릴리스에 더한다. 버전 올림·커밋·태그는 다시 하지 않는다.
library;

import 'dart:io';

import 'package:daylight_taskbench/core/command_runner.dart';

import '../git/commands.dart';
import '../github/models.dart';
import '../repo/repo_controller.dart';

/// 릴리스 파일이 어느 OS용인가.
enum PackageOs { macos, windows, linux }

/// 게시 전에 채워야 하는 OS. Linux는 선택이라 없어도 "다 올라감"이다.
const requiredPackageOses = {PackageOs.macos, PackageOs.windows};

/// 이 컴퓨터의 OS. 패키지를 만들 수 없는 OS면 null.
PackageOs? get thisPackageOs => Platform.isMacOS
    ? PackageOs.macos
    : Platform.isWindows
    ? PackageOs.windows
    : Platform.isLinux
    ? PackageOs.linux
    : null;

/// 파일 이름으로 OS를 고른다 (`DaylightTaskbench-0.8.0-macos-universal.dmg`). 체크섬 등은 null.
PackageOs? packageOsOf(String assetName) {
  final n = assetName.toLowerCase();
  bool has(List<String> words) => words.any(n.contains);
  if (has(['macos', 'darwin', 'osx'])) return PackageOs.macos;
  if (has(['windows', 'win64', 'win-x64', 'win32'])) return PackageOs.windows;
  if (has(['linux'])) return PackageOs.linux;
  if (has(['.dmg', '.pkg'])) return PackageOs.macos;
  if (has(['.exe', '.msi', '.msix'])) return PackageOs.windows;
  final linuxFile = has(['.appimage', '.deb', '.rpm', '.flatpak', '.snap']);
  if (linuxFile) return PackageOs.linux;
  return null;
}

/// [os]에서 바로 실행해 설치하는 파일. 없으면(Linux의 tar.gz 등) null.
ReleaseAsset? installerFor(PackageOs os, Iterable<ReleaseAsset> assets) {
  final suffixes = switch (os) {
    PackageOs.windows => ['.exe', '.msi', '.msix'],
    PackageOs.macos => ['.dmg', '.pkg'],
    PackageOs.linux => const <String>[],
  };
  return assets
      .where((a) => packageOsOf(a.name) == os)
      .where((a) => suffixes.any(a.name.toLowerCase().endsWith))
      .firstOrNull;
}

/// 설치 파일을 이 컴퓨터에 준비한다. 방금 만든 `dist/`의 것이 올라간 것과 크기가 같으면 그것을,
/// 아니면(CI·다른 컴퓨터·임시 worktree에서 만든 것) 릴리스에서 임시 폴더로 받는다.
Future<({String? path, CommandResult result})> fetchInstaller(
  RepoController repo,
  String tag,
  ReleaseAsset asset,
) async {
  final sep = Platform.pathSeparator;
  final built = File('${repo.root}${sep}dist$sep${asset.name}');
  if (built.existsSync() && built.lengthSync() == asset.size) {
    return (path: built.path, result: const CommandResult(0, '', ''));
  }
  final dir = await Directory.systemTemp.createTemp('taskbench-install-');
  final result = await repo.execute(
    GhCommands.releaseDownload(tag, asset.name, dir.path),
  );
  return (path: result.ok ? '${dir.path}$sep${asset.name}' : null, result: result);
}

/// 한 릴리스에 어느 OS가 올라갔는가.
class PackageCoverage {
  PackageCoverage(Iterable<String> assetNames)
    : uploaded = {for (final a in assetNames) ?packageOsOf(a)};

  factory PackageCoverage.of(GitHubRelease release) =>
      PackageCoverage(release.assets.map((a) => a.name));

  final Set<PackageOs> uploaded;

  /// 아직 없는 필수 OS (macOS·Windows 순서).
  List<PackageOs> get missing => [
    for (final os in PackageOs.values)
      if (requiredPackageOses.contains(os) && !uploaded.contains(os)) os,
  ];

  /// 필수 OS가 다 올라갔다 — 게시해도 된다.
  bool get complete => missing.isEmpty;

  bool has(PackageOs os) => uploaded.contains(os);
}

/// 로컬 [tag]를 원격과 같게 맞춘 결과.
class TagSync {
  const TagSync({required this.ok, this.from, this.to, this.error = ''});

  /// 원격의 태그를 받아 로컬과 같아졌다. false면 옛 로컬 태그로 진행하면 안 된다.
  final bool ok;

  /// 로컬 태그가 원격과 달라 바꿨을 때만: 옛 커밋 → 새 커밋 (짧은 해시).
  final String? from;
  final String? to;
  final String error;

  bool get updated => from != null;
}

/// 원격의 [tag]를 강제로 받아 로컬 태그를 원격과 같게 맞춘다. 릴리스를 다시 태그(재태그)하면 다른
/// 컴퓨터에는 옛 태그가 남는데, 보통의 fetch는 이미 있는 태그를 갱신하지 않기 때문이다.
/// 받지 못하면(네트워크·원격에 태그 없음) 실패를 돌려준다 — 옛 로컬 태그로 조용히 진행하지 않는다.
Future<TagSync> syncTagFromRemote(RepoController repo, String tag, {required String remote}) async {
  final ref = 'refs/tags/$tag';
  // `^{commit}`은 Windows의 cmd가 `^`를 지워 쓰지 않는다 — rev-list가 주석 태그도 커밋까지 벗긴다.
  Future<String?> commit() async {
    final r = await repo.read(['git', 'rev-list', '-n', '1', ref]);
    return r.ok && r.stdout.trim().isNotEmpty ? r.stdout.trim() : null;
  }

  final before = await commit();
  final fetched = await repo.execute(['git', 'fetch', '-q', remote, '+$ref:$ref']);
  if (!fetched.ok) return TagSync(ok: false, error: fetched.combined);
  final after = await commit();
  if (after == null) return const TagSync(ok: false);
  if (before != null && before != after) {
    String short(String sha) => sha.length > 7 ? sha.substring(0, 7) : sha;
    return TagSync(ok: true, from: short(before), to: short(after));
  }
  return const TagSync(ok: true);
}

/// 지금 체크아웃의 파일이 [tag]와 같은가. 로컬 태그를 읽을 뿐이니 먼저 [syncTagFromRemote]로 원격과
/// 맞춰 둔다. 태그를 찾지 못하면 null.
Future<bool?> checkoutMatchesTag(RepoController repo, String tag) async {
  final found = await repo.read(['git', 'rev-parse', '-q', '--verify', 'refs/tags/$tag']);
  if (!found.ok) return null;
  // 트리끼리 비교한다. `^{tree}`는 Windows의 cmd가 `^`를 지워 쓰지 않는다 — `<rev>:`가 같은 트리다.
  final head = await repo.read(['git', 'rev-parse', 'HEAD:']);
  final tagged = await repo.read(['git', 'rev-parse', '$tag:']);
  return head.ok && tagged.ok && head.stdout.trim() == tagged.stdout.trim();
}

/// 체크아웃이 태그와 다를 때 패키지를 만드는 임시 worktree의 위치 (미리 보기용 이름).
const packageWorktreeHint = '<temp>/taskbench-package-…';

/// 확인 창에 보여 줄 명령. 체크아웃이 태그와 다르면 임시 worktree에서 만든다 — 지금 브랜치와
/// 커밋하지 않은 변경은 건드리지 않는다.
List<List<String>> packageCommandsFor(
  String tag, {
  required bool inPlace,
  String worktree = packageWorktreeHint,
}) => [
  if (!inPlace) ['git', 'worktree', 'add', '--detach', worktree, tag],
  GhCommands.packageUpload(tag),
  if (!inPlace) GitCommands.worktreeRemove(worktree, force: true),
];

/// 이 컴퓨터의 패키지를 만들어 [tag] 릴리스에 올린다. [inPlace]가 아니면 임시 worktree를 만들어
/// 거기서 빌드하고 지운다. 출력은 명령 로그에 남는다.
Future<CommandResult> uploadPackageForTag(
  RepoController repo,
  String tag, {
  required bool inPlace,
}) {
  if (inPlace) return repo.execute(GhCommands.packageUpload(tag));
  return repo.hold(() async {
    final dir = await Directory.systemTemp.createTemp('taskbench-package-');
    final add = await repo.runner.run([
      'git',
      'worktree',
      'add',
      '--detach',
      dir.path,
      tag,
    ], workingDirectory: repo.root);
    if (!add.ok) {
      await _deleteQuietly(dir);
      return add;
    }
    try {
      return await repo.runner.run(
        GhCommands.packageUpload(tag),
        workingDirectory: dir.path,
      );
    } finally {
      await repo.runner.run(
        GitCommands.worktreeRemove(dir.path, force: true),
        workingDirectory: repo.root,
      );
      await _deleteQuietly(dir);
      await repo.read(GitCommands.worktreePrune);
    }
  });
}

Future<void> _deleteQuietly(Directory dir) async {
  try {
    if (dir.existsSync()) await dir.delete(recursive: true);
  } on FileSystemException {
    // 임시 폴더라 남아도 괜찮다.
  }
}
